class MetadataImportTemplate

  TITLE_KEYS = %w(doctor professor professor_with_promotion).freeze

  EVENT_FIELDS = %i(display_date start_date end_date).freeze

  def self.event_column_key(event_type_id, field)
    :"event_#{event_type_id}_#{field}"
  end

  def initialize(project, locale)
    @locale = locale
    @project = project
    @csv = CSV.generate(**CSV_OPTIONS.merge(headers: true)) do |csv|
      csv << columns_hash.values
    end
  end

  def csv
    @csv
  end

  def columns_hash
    hash = {}
    hash.update(default_interview_columns)
    hash.update(default_interviewee_columns)
    hash.update(default_contributor_columns)
    hash.update(registry_reference_type_import_metadata_field_columns)
    hash.update(event_type_columns)
    hash
  end

  def default_interview_columns
    [
      :archive_id,
      :signature_original,
      :primary_language_id,
      :secondary_language_id,
      :primary_translation_language_id,
      :secondary_translation_language_id,
      :collection_id,
      :interview_date,
      :publication_date,
      :media_type,
      :duration,
      :observations,
      :description,
      :tape_count,
      :link_to_interview,
      :notes,
    ].inject({}) do |mem, c| 
      mem[c] = TranslationValue.for("metadata_labels.#{c}", @locale).strip
      mem
    end.merge(
      include_notes_in_transcript_pdf: TranslationValue.for(
        'activerecord.attributes.interview.include_notes_in_transcript_pdf', @locale
      ).strip
    )
  end

  def default_interviewee_columns
    [
      :title,
      :first_name,
      :last_name,
      :birth_name,
      :alias_names,
      :other_first_names,
      :pseudonym_first_name,
      :pseudonym_last_name,
      :use_pseudonym,
      :person_description,
      :gender,
      :date_of_birth,
      :biography,
      :biography_public,
    ].inject({}) do |mem, c| 
      mem[c] = TranslationValue.for("activerecord.attributes.person.#{c}", @locale).strip
      mem
    end
  end

  def default_contributor_columns
    @project.contribution_types.where(use_in_export: true).inject({}) do |mem, c| 
      mem[c.code.to_sym] = TranslationValue.for("contributions.#{c.code}", @locale).strip
      mem
    end
  end

  # Returns the localized abbreviated title for a Person title enum key (female form, as in the export).
  #
  # @param title [String, nil] Person title enum key, e.g. "professor_with_promotion"
  # @param locale [Symbol, String] Locale for the TranslationValue lookup
  # @return [String, nil] Abbreviated title such as "Prof. Dr." or nil if no title is set
  def self.title_label(title, locale)
    return nil if title.blank?

    TranslationValue.for("modules.person.abbr_titles.#{title}_female", locale)
  end

  def event_type_columns
    @project.event_types.order(:id).inject({}) do |mem, event_type|
      name = event_type.name(@locale)
      EVENT_FIELDS.each do |field|
        label = TranslationValue.for("activerecord.attributes.event.#{field}", @locale).strip
        label = "#{name} #{label}"
        label += ' (mm/dd/yyyy)' unless field == :display_date
        mem[self.class.event_column_key(event_type.id, field)] = label
      end
      mem
    end
  end

  def registry_reference_type_import_metadata_field_columns
    topic = TranslationValue.for('direct_topic', @locale)
    @project.registry_reference_type_import_metadata_fields.inject({}) do |mem, field|
      label = field.label(@locale)
      mem["rrt_#{field.registry_reference_type_id}".to_sym] = label
      mem["rrt_sub_#{field.registry_reference_type_id}".to_sym] = "#{label} (#{topic})"
      mem
    end
  end

end
