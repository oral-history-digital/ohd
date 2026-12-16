# frozen_string_literal: true

# Validates edit-table CSV rows and imports transcript data or references in one transaction.
class EditTableImport
  # @return [Array<Hash>] Register links omitted by the latest validation or successful import
  attr_reader :warnings

  # @return [Array<Hash>] Non-blocking warnings for ignored translation columns
  attr_reader :translation_column_warnings

  attr_accessor :file_path, :sheet, :interview, :contributions,
                :original_locale, :only_references, :locale

  # @param interview [Interview] Authorized destination interview
  # @param file_path [String] Uploaded CSV path
  # @param locale [String] Header language
  # @param only_references [Boolean] Whether to update existing segment references
  # @param options [Hash] Contribution updates and optional skipping of invalid register links
  def initialize(interview, file_path, locale, only_references = false, **options)
    @interview = interview
    @contributions = @interview.contributions_hash
    @original_locale = @interview.alpha3
    @file_path = file_path
    @locale = locale
    @only_references = only_references
    @options = options
    @skip_invalid_register_links = ActiveModel::Type::Boolean.new.cast(options[:skip_invalid_register_links])
    @warnings = []
    @sheet = parse_sheet
  end

  # Reads translated edit-table headers, preserving tab and semicolon precedence before comma detection.
  # @return [Array<Hash>] Rows mapped to the interview's translated column headings
  # @raise [Timecode::ImportFormatError] If this is a transcript file, headers are invalid, or the CSV delimiter is invalid
  def parse_sheet
    labels = interview.edit_table_headers(locale)
    headers = translated_header_patterns(labels)
    csv = ImportTableReader.open(
      file_path,
      headers: headers,
      labels: labels,
      preferred_delimiters: [CSV_OPTIONS.fetch(:col_sep), ';'],
      expected_format: :edit_table
    )
    source = csv.sheet('default')
    rows = ImportValidation.parse_table(source, headers: headers, labels: labels)
    source_headers = source.row(source.header_line)
    duplicates = headers.filter_map do |column, pattern|
      next unless source_headers.grep(pattern).many?

      ImportValidation.issue('file.ambiguous_header', params: { column: labels.fetch(column) })
    end
    raise Timecode::ImportFormatError, duplicates if duplicates.any?

    @translation_column_warnings = unassigned_translation_warnings(source_headers)
    rows
  end

  # Accepts database-translated headings in any language, preserving content-language suffixes.
  # @param labels [Hash{Symbol => String}] Current UI labels for fallback matching and diagnostics
  # @return [Hash{Symbol => Regexp}] Exact translated alternatives for each required column
  def translated_header_patterns(labels)
    @translated_header_labels = self.class.header_labels
    self.class.header_patterns(labels, original_locale: original_locale, translations: @translated_header_labels)
  end

  # Loads translated column labels used by edit-table parsing and format detection.
  # @return [Hash{String => Array<String>}] Nonblank labels in every stored language
  def self.header_labels
    prefix = 'edit_column_header.'
    TranslationValue.where(TranslationValue.arel_table[:key].matches("#{prefix}%")).includes(:translations).to_h do |value|
      [value.key.delete_prefix(prefix), value.translations.filter_map { |translation| translation.value.presence }]
    end
  end

  # Builds exact heading patterns from the edit-table definitions.
  # @param labels [Hash{Symbol => String, nil}] Required columns and optional current-locale labels
  # @param original_locale [String, nil] Original transcript language; nil accepts any transcript language
  # @param translations [Hash{String => Array<String>}] Stored translated column labels
  # @param ignore_case [Boolean] Whether format detection should ignore heading case
  # @return [Hash{Symbol => Regexp}] Accepted headings, preserving content-language suffixes
  def self.header_patterns(labels, original_locale: nil, translations: header_labels, ignore_case: false)
    labels.to_h do |column, label|
      field = column.to_s.sub(/_(?:[a-z]{3}(?:-[a-z]{3})?)\z/, '')
      language = column.to_s.delete_prefix(field).delete_prefix('_')
      headings = translations.fetch(field, []).map do |text|
        language.empty? ? text : "#{text} (#{language})"
      end
      patterns = [label, *headings].compact.uniq.map do |heading|
        replacement = original_locale ? Regexp.escape(original_locale) : '[a-z]{3}(?:-[a-z]{3})?'
        pattern = Regexp.escape(heading).gsub(Regexp.escape('%{original_locale}'), replacement)
        Regexp.new("\\A#{pattern}\\z", ignore_case ? Regexp::IGNORECASE : 0)
      end
      [column, Regexp.union(patterns)]
    end
  end

  # Reports translation columns that cannot be imported without a translation-language assignment.
  # References-only imports do not read translation text and need no such warning.
  # @param headers [Array<Object>] Source header cells, including otherwise ignored extra columns
  # @return [Array<Hash>] One advisory warning per unassigned translation language
  def unassigned_translation_warnings(headers)
    return [] if only_references

    label = TranslationValue.for('edit_column_header.translation', locale)

    # Parse the label and language with a fixed pattern; compare translated labels as plain strings.
    labels = [label, *@translated_header_labels.fetch('translation', [])].uniq
    pattern = /\A(.+?)\s*\(\s*([a-z]{3}(?:-[a-z]{3})?)\s*\)\z/i

    languages = headers.filter_map do |header|
      match = header.to_s.strip.match(pattern)
      next unless match && labels.any? { |candidate| candidate.casecmp?(match[1]) }

      match[2].downcase
    end.uniq
    (languages - interview.translation_alpha3s).map do |language|
      ImportValidation.issue(
        'translation.unassigned_language', params: { language: language, column: "#{label} (#{language})" }
      )
    end
  end

  # Validates every row before applying the table in one transaction.
  # @return [void]
  # @raise [Timecode::ImportFormatError] If timestamps or target segments are invalid
  def process
    # Combine indexing requests and enqueue them only after the import commits.
    RefreshSearchIndexJob.batch do
      interview.with_lock(requires_new: true) do
        validate!
        unless only_references
          interview.tapes.each(&:destroy!)
          interview.find_or_create_tapes(sheet.map { |row| row[:tape_number].to_i }.max)
        end
        import_rows
        interview.touch
      end
    end
  end

  # Checks timestamps, project-owned register links, and references-only targets without writing.
  #
  # @return [Array<Hash>] Validated table rows
  # @raise [Timecode::ImportFormatError] If timestamps, register links, or targets are invalid
  def validate!
    @warnings = []
    self.sheet = parse_sheet
    proposed = TranscriptImportContributions.resolve(interview, @options[:contributions_attributes])
    self.contributions = proposed.each_with_object({}) do |contribution, result|
      result[contribution.person_id] = contribution.speaker_designation if contribution.speaker_designation
    end
    validate_rows!
    sheet
  end

  # Writes prevalidated rows and raises on failed writes.
  # @return [void]
  def import_rows
    sheet.each do |row|
      unless only_references
        speaker_ids = contributions.select { |_person_id, label| label == row[:speaker_designation] }.keys
        speaker_id = speaker_ids.one? ? speaker_ids.first : nil

        translations_attributes = []
        (interview.alpha3s | interview.project.available_locales.map{|l| ISO_639.find(l).alpha3}).each do |locale|
          text = nil
          if locale == original_locale
            text = row[:transcript]
          else
            text = row["translation_#{locale}".to_sym]
          end

          translations_attributes << {
            locale: locale,
            text: text,
            mainheading: row["mainheading_#{locale}".to_sym],
            subheading: row["subheading_#{locale}".to_sym],
          } if text || row["mainheading_#{locale}".to_sym] || row["subheading_#{locale}".to_sym]
        end

        segment = Segment.create!(
          interview_id: interview.id,
          tape_id: interview.tapes.where(number: row[:tape_number]).first.id,
          speaker_id: speaker_id,
          timecode: row[:timecode],
          translations_attributes: translations_attributes
        )
        segment.update_has_heading
        segment.save!
        create_annotations(row, interview, segment)
      else
        segment = row[:segment]
        interview.project.available_locales.map{|l| ISO_639.find(l).alpha3}.each do |locale|
          segment.update!(
            mainheading: row["mainheading_#{locale}".to_sym],
            subheading: row["subheading_#{locale}".to_sym],
            locale: locale,
            has_heading: true
          ) if row["mainheading_#{locale}".to_sym] || row["subheading_#{locale}".to_sym]
        end
      end
      create_references(row, interview, segment)
    end
  end

  # Checks timestamps and resolves references-only rows within this interview.
  # @return [void]
  # @raise [Timecode::ImportFormatError] If any row is invalid or ambiguous
  def validate_rows!
    errors = registry_reference_issues
    if @skip_invalid_register_links
      @warnings = errors
      errors = []
    end
    errors << ImportValidation.issue('edit_table.empty') if sheet.empty?

    previous = {}
    parsed_rows = []
    sheet.each_with_index do |row, index|
      location = { row: index + 2, tape: row[:tape_number], field: 'timecode' }
      raw = row[:timecode]

      # Validate timecodes
      begin
        row[:timecode] = Timecode.parse_import(raw.is_a?(String) ? raw.strip : raw)
      rescue Timecode::ImportFormatError => e
        errors.concat(ImportValidation.contextualize(e.issues, value: raw, location: location))
        next
      end

      # Validate tape number
      number = row[:tape_number].to_s
      unless /\A[1-9][0-9]*\z/.match?(number)
        errors << ImportValidation.issue('tape.invalid_number', params: { value: row[:tape_number] }, location: location.merge(field: 'tape_number'))
        next
      end

      timecode = row[:timecode]
      parsed_rows << row.merge(original: raw, location: location)
      # Compare by length first, then by digits, which handles hours above 99.
      if previous[number] && ([timecode.length, timecode] <=> [previous[number].length, previous[number]]).negative?
        errors << ImportValidation.issue('timecode.out_of_order', params: { value: raw, previous: previous[number] }, location: location)
      end

      previous[number] = timecode
      next unless only_references

      # References-only updates must identify one segment by tape and timecode alone.
      tape = interview.tapes.find_by(number: number)
      matches = tape ? tape.segments.where(timecode: timecode).to_a : []
      if matches.one?
        row[:segment] = matches.first
      elsif matches.size > 1
        errors << ImportValidation.issue('segment.duplicate_existing',
          params: { value: raw, count: matches.size, timecode: timecode }, location: location)
      else
        errors << ImportValidation.issue('segment.not_unique', params: { value: raw }, location: location)
      end
    end
    errors.concat(ImportValidation.duplicate_timecode_issues(parsed_rows))
    raise Timecode::ImportFormatError.new(errors) if errors.any?
  end

  # Resolves all supplied register IDs in one project-scoped lookup before any writes.
  # Keeps resolved records on each row for reuse when creating links.
  # @return [Array<Hash>] Row-specific errors or skip warnings for missing, foreign, or malformed IDs
  def registry_reference_issues
    row_ids = sheet.map do |row|
      value = row[:registry_references].to_s
      value.blank? ? [] : value.split('#', -1).map(&:strip).uniq
    end
    ids = row_ids.flatten.grep(/\A[1-9][0-9]*\z/).uniq
    entries = interview.project.registry_entries.where(id: ids).index_by { |entry| entry.id.to_s }
    sheet.each_with_index.filter_map do |row, index|
      missing = row_ids[index].reject { |id| entries.key?(id) }
      row[:registry_entries] = entries.values_at(*row_ids[index]).compact
      next if missing.empty?

      ImportValidation.issue(
        @skip_invalid_register_links ? 'registry.entries_skipped' : 'registry.entries_not_found',
        params: { ids: missing.join(', '), count: missing.size },
        location: { row: index + 2, tape: row[:tape_number], field: 'registry_references' }
      )
    end
  end

  # Creates links using the project-owned entries resolved during validation.
  # @param row [Hash] Validated row with resolved register entries
  # @param interview [Interview] Authorized destination interview
  # @param ref_object [Segment] Segment receiving the links
  # @return [void]
  def create_references(row, interview, ref_object)
    row.fetch(:registry_entries).each do |registry_entry|
      RegistryReference.create!(
        registry_entry: registry_entry,
        ref_object_id: ref_object.id,
        ref_object_type: ref_object.class.name,
        ref_position: 0,
        original_descriptor: '',
        ref_details: '',
        ref_comments: '',
        ref_info: '',
        workflow_state: 'checked',
        interview_id: interview.id
      )
      registry_entry.touch
    end
  end

  def create_annotations(row, interview, segment)
    annotations_with_translations = {}
    interview.annotation_alpha3s.map do |alpha3|
      annotations_with_translations[alpha3] = row["annotation_#{alpha3}".to_sym]&.split('#')
    end

    original = annotations_with_translations[interview.alpha3]
    if original
      while original&.length > 0
        translations_attributes = []
        interview.annotation_alpha3s.each do |alpha3|
          translations_attributes << {
            text: annotations_with_translations[alpha3]&.pop,
            locale: alpha3
          }
        end

        Annotation.create!(
          segment_id: segment.id,
          interview_id: interview.id,
          workflow_state: "public",
          translations_attributes: translations_attributes
        )
      end
    end
  end
end
