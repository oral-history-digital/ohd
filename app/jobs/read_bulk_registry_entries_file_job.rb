class ReadBulkRegistryEntriesFileJob < ApplicationJob
  queue_as :default

  def perform(opts)
    read_file(opts[:file_path], opts[:project], opts[:locale])
  end

  def read_file(file_path, project, locale)
    I18n.locale = locale
    registry_name_type = project.registry_name_types.find_by code: "spelling"

    csv = Roo::CSV.new(file_path, csv_options: CSV_OPTIONS)
    if csv.first.length == 1
      csv = Roo::CSV.new(file_path, csv_options: CSV_OPTIONS.merge(col_sep: ";"))
    end

    csv.each_with_index do |data, index|
      unless index == 0

        parent_name = data[0]
        parent_id   = data[1]
        name        = data[2]
        id          = data[3]
        description = data[4]
        latitude    = data[5]
        longitude   = data[6]
        gnd_id      = data[7]
        osm_id      = data[8]
        wikidata_id = data[9]
        geonames_id = data[10]
        factgrid_id = data[11]
        references  = data[12]

        begin
          unless name.blank? && id.blank?
            entry = nil
            entry_attributes = {
              descriptor: name, 
              code: name && name.downcase.gsub(/\s+/, "_"),
              latitude: latitude,
              longitude: longitude,
              notes: description,
              workflow_state: 'public',
              list_priority: false,
              project_id: project.id,
              gnd_id: gnd_id,
              osm_id: osm_id,
              wikidata_id: wikidata_id,
              geonames_id: geonames_id,
              factgrid_id: factgrid_id,
              registry_references_attributes: (references || '').split('#').filter_map do |ref|
                archive_id, registry_reference_type_code = ref.split(':')
                registry_reference_type = project.registry_reference_types.find_by(code: registry_reference_type_code)
                next unless registry_reference_type

                ref_object_type = registry_reference_type.metadata_field&.ref_object_type
                next unless %w[Person Interview].include?(ref_object_type)

                interview = Interview.find_by(archive_id: archive_id)
                next unless interview

                ref_object = ref_object_type == 'Person' ? interview.interviewee : interview
                next unless ref_object

                {
                  archive_id: archive_id,
                  registry_reference_type_id: registry_reference_type.id,
                  ref_object_type: ref_object_type,
                  ref_object_id: ref_object.id,
                  interview_id: interview.id,
                  ref_position: 0,
                  workflow_state: 'checked'
                }
              end
            }
            parent = nil

            #
            # if id is given the entry will be updated,
            # otherwise it will be created
            #
            if id
              entry = RegistryEntry.find(id)
              entry.update(entry_attributes)
            else
              entry = RegistryEntry.create(entry_attributes)
              if entry.errors.any?
                raise "Error creating entry with attributes #{entry_attributes}: #{entry.errors.full_messages.join(', ')}"
              else
                RegistryName.create(
                  registry_entry_id: entry.id,
                  registry_name_type_id: registry_name_type.id,
                  name_position: 0,
                  descriptor: name,
                  locale: locale
                )
              end
            end

            #
            # reset counter-cache-columns
            #
            RegistryEntry.reset_counters(entry.id, :registry_references, :ancestors, :descendants)


            #
            # Parent`s attributes won`t update!
            # A parent is searched for by id if given.
            # Otherwise a parent is searched by name.
            #
            # To update a parent`s attributes, the parent has to be written in a row with it`s 
            # id and attributes like a normal entry.
            #
            if parent_id
              parent = RegistryEntry.find(parent_id)
            elsif !parent_id && parent_name
              parent = RegistryEntry.joins(registry_names: :translations).
                where("registry_name_translations.descriptor": parent_name).
                where(project_id: project.id).first
            end

            RegistryHierarchy.find_or_create_by(ancestor_id: parent.id, descendant_id: entry.id) if parent
          end
        end
      end
    end
    project.registry_entries.update_all(updated_at: Time.now)
  end

end

