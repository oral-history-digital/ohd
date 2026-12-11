class MetadataImport

  attr_accessor :file_path, :project, :locale, :sheet

  def initialize(file_path, project, locale)
    I18n.locale = locale
    @file_path = file_path
    @project = project
    @locale = locale
    @sheet = parse_sheet
  end

  def parse_sheet
    csv = Roo::Spreadsheet.open(file_path, { csv_options: CSV_OPTIONS })
    if csv.first.length == 1
      csv = Roo::Spreadsheet.open(file_path, { csv_options: CSV_OPTIONS.merge(col_sep: ';') })
    end
    csv.sheet('default').parse(MetadataImportTemplate.new(project, locale).columns_hash.merge({clean: true}))
  end

  def process
    sheet.each do |row|

      interview = update_or_create_interview(project, row)

      interview.find_or_create_tapes(row[:tape_count])

      interviewee = update_or_create_interviewee(project, interview, row)

      project.contribution_types.each do |contribution_type|
        if contribution_type.use_in_export# && contribution_type.code != 'interviewee'
          create_contributions(interview, row[contribution_type.code.to_sym], contribution_type.code)
        end
      end

      project.registry_reference_type_import_metadata_fields.each do |field|
        registry_entries = find_or_create_registry_entries(field, row, locale)
        next if registry_entries.empty?

        ref_object = field.ref_object_type == 'Interview' ? interview : interviewee
        if ref_object.nil?
          Rails.logger.warn(
            "MetadataImport: no #{field.ref_object_type} for #{interview.archive_id}, " \
            "skipping metadata field #{field.name}"
          )
          next
        end

        destroy_references(ref_object, field.registry_reference_type_id, interview)
        create_references(registry_entries, interview, ref_object, field.registry_reference_type_id)
      end

      update_or_create_events(interviewee, row) if interviewee

      interview.touch
    end
  end

  # Creates or updates the interview of one import row from the row's interview columns.
  #
  # @param project [Project] Project owning the interview
  # @param row [Hash] Parsed CSV row
  # @return [Interview] Persisted interview
  # @raise [RuntimeError] If the row cannot be stored, e.g. because the archive_id does not
  #   match the project's archive_id configuration or the media type is missing
  def update_or_create_interview(project, row)
    interview_data = {
      project_id: project.id,
      archive_id: row[:archive_id],
      signature_original: row[:signature_original],
      collection_id: row[:collection_id] && find_or_create_collection(row[:collection_id], project).id,
      interview_date: row[:interview_date],
      publication_date: row[:publication_date],
      media_type: row[:media_type] && row[:media_type].downcase,
      duration: row[:duration],
      observations: row[:observations],
      description: row[:description],
      notes: row[:notes],
      pseudo_links: row[:link_to_interview],
      include_notes_in_transcript_pdf: row[:include_notes_in_transcript_pdf].present? ? truthy?(row[:include_notes_in_transcript_pdf]) : nil,
    }

    interview = Interview.find_by_archive_id(row[:archive_id])

    interview_languages_attributes = []

    %w(primary secondary primary_translation secondary_translation).each do |spec|
      language = find_language(row["#{spec}_language_id".to_sym])
      interview_languages_attributes << {
        language: language,
        spec: spec
      } if language && language != interview&.send("#{spec}_language")  
    end

    interview_data[:interview_languages_attributes] = interview_languages_attributes

    if interview
      interview.update interview_data.select{|k,v| v != nil}
    else
      interview = Interview.create interview_data
    end

    unless interview.persisted?
      raise "MetadataImport: could not save interview #{row[:archive_id].inspect}: " \
        "#{interview.errors.full_messages.join(', ')}"
    end

    interview
  end

  def create_default_tape(interview)
    Tape.find_or_create_by interview_id: interview.id, media_id: "#{interview.archive_id.upcase}_01_01", workflow_state: "digitized", time_shift: 0, number: 1 
  end

  # Creates or updates the interviewee (and its contribution) of one import row.
  #
  # @param project [Project] Project owning the person
  # @param interview [Interview] Persisted interview of the row
  # @param row [Hash] Parsed CSV row
  # @return [Person] Interviewee of the interview
  def update_or_create_interviewee(project, interview, row)
    interviewee_data = {
      project_id: project.id,
      title: title_key(row[:title]),
      first_name: row[:first_name],
      last_name: row[:last_name],
      birth_name: row[:birth_name],
      alias_names: row[:alias_names],
      other_first_names: row[:other_first_names],
      pseudonym_first_name: row[:pseudonym_first_name],
      pseudonym_last_name: row[:pseudonym_last_name],
      use_pseudonym: %w(yes y ja j true t).include?(row[:use_pseudonym]) ? true : false,
      description: row[:person_description],
      gender: gender(row[:gender]),
      date_of_birth: row[:date_of_birth],
      biography: {text: row[:biography], workflow_state: %w(yes y ja j true t).include?(row[:biography_public]) ? 'public' : 'unshared'},
    }.select{|k,v| v != nil}

    interviewee = interview.interviewee

    if interviewee
      interviewee.update interviewee_data
    else
      interviewee = Person.find_or_create_by project_id: project.id, first_name: row[:first_name], last_name: row[:last_name]
      interviewee.update interviewee_data
      Contribution.create(
        person_id: interviewee.id,
        interview_id: interview.id,
        contribution_type_id: project.contribution_types.find_by_code('interviewee').id,
        workflow_state: 'public'
      )
    end

    interviewee
  end

  # Creates or updates the interviewee's events for every event type of the project
  # whose start date column is filled. Rows without a start date leave events untouched.
  #
  # @param interviewee [Person] Interviewee owning the events
  # @param row [Hash] Parsed CSV row
  # @return [void]
  def update_or_create_events(interviewee, row)
    project.event_types.order(:id).each do |event_type|
      start_date = parse_date(row[MetadataImportTemplate.event_column_key(event_type.id, :start_date)])
      next unless start_date

      end_date = parse_date(row[MetadataImportTemplate.event_column_key(event_type.id, :end_date)]) || start_date
      display_date = row[MetadataImportTemplate.event_column_key(event_type.id, :display_date)].presence

      event = Event.find_or_initialize_by(eventable: interviewee, event_type_id: event_type.id)
      event.start_date = start_date
      event.end_date = end_date
      event.display_date = display_date if display_date
      event.save!
    end
  end

  # Maps a title label or enum key from the import file to a Person title key.
  # Labels are matched against the localized female TranslationValues.
  #
  # @param value [String, nil] Title label such as "Dr.", "Prof." or "Prof. Dr."
  # @return [String, nil] Person title enum key or nil for blank/unknown values
  def title_key(value)
    return nil if value.blank?

    value = value.strip
    MetadataImportTemplate::TITLE_KEYS.find do |key|
      MetadataImportTemplate.title_label(key, @locale) == value
    end || (Person.titles.key?(value) ? value : nil)
  end

  # Parses a mm/dd/yyyy date from the import file.
  #
  # @param value [String, nil] Date string in the format mm/dd/yyyy
  # @return [Date, nil] Parsed date or nil when blank or invalid
  def parse_date(value)
    return nil if value.blank?

    Date.strptime(value.to_s.strip, '%m/%d/%Y')
  rescue Date::Error
    nil
  end

  # @param value [String, nil] Cell value
  # @return [Boolean] true for common affirmative spellings
  def truthy?(value)
    %w(yes y ja j true t).include?(value.to_s.strip.downcase)
  end

  def gender(name)
    if name
      case name.downcase
      when 'm', 'male', 'man', 'männlich', 'mann'
        'male'
      when 'f', 'female', 'w', 'woman', 'weiblich', 'frau'
        'female'
      when 'd', 'diverse', 'divers'
        'diverse'
      else
        'not_specified'
      end
    end
  end
   
  def find_or_create_collection(name, project)
    project.collections.where(name: name).first_or_create
  end

  def find_language(name)
    Language.find_by_code_or_name(name) || Language.find_with_iso_code(name)
  end

  def create_contributions(interview, contributors_string, contribution_type)
    contributors_string && contributors_string.split(/#\s*/).each do |contributor_string|
      contributor_string.sub(/\"/, '') if contributor_string.count("\"") == 1
      last_name, first_name = contributor_string.split(/,\s*/)
      contributor = Person.find_or_create_by first_name: first_name, last_name: last_name, project_id: interview.project.id
      Contribution.create(
        person_id: contributor.id,
        interview_id: interview.id,
        contribution_type_id: interview.project.contribution_types.find_by_code(contribution_type).id,
        workflow_state: 'public'
      )
    end
  end

  def find_or_create_registry_entries(field, row, locale)
    col_key = "rrt_#{field.registry_reference_type_id}".to_sym
    sub_category_col_key = "rrt_sub_#{field.registry_reference_type_id}".to_sym

    field_rrt_re = field.registry_reference_type.registry_entry
    sub_category = row[sub_category_col_key].strip.chomp if row[sub_category_col_key]

    sub_category_registry_entry = sub_category && field_rrt_re.find_descendant_by_name(sub_category, locale) ||
      (!field_rrt_re.project.umbrella? && sub_category && field_rrt_re.create_child(sub_category, locale))

    registry_entries = row[col_key] && row[col_key].split('#').map do |name|
      name.sub(/\"/, '') if name.count("\"") == 1
      field_rrt_re.find_descendant_by_name(name, locale) || 
        (!field_rrt_re.project.umbrella? && (sub_category_registry_entry || field_rrt_re).create_child(name, locale))
    end || []

    (registry_entries.empty? ? [sub_category_registry_entry] : registry_entries).compact.uniq
  end

  def create_references(registry_entries, interview, ref_object, ref_type_id=nil)
    registry_entries.each do |registry_entry|
      if registry_entry
        RegistryReference.create(
          registry_entry_id: registry_entry.id,
          ref_object_id: ref_object.id,
          ref_object_type:ref_object.class.name,
          registry_reference_type_id: ref_type_id,
          ref_position: 0,
          original_descriptor: "",
          ref_details: "",
          ref_comments: "",
          ref_info: "",
          workflow_state: "checked",
          interview_id: interview.id
        )
        registry_entry.touch
      end
    end
  end

  # Deletes the references of one ref object for a metadata field, limited to the imported interview.
  #
  # @param ref_object [Interview, Person, nil] Object the references belong to
  # @param ref_type_id [Integer, nil] Registry reference type of the metadata field
  # @param interview [Interview] Imported interview
  # @return [void]
  def destroy_references(ref_object, ref_type_id, interview)
    return if ref_object.nil? || ref_type_id.nil?

    ref_object.registry_references.where(
      registry_reference_type_id: ref_type_id,
      interview_id: interview.id
    ).destroy_all
  end
end
