# frozen_string_literal: true

# Opens import spreadsheets, detects the wrong import type, and selects CSV delimiters.
# Existing preferred formats take precedence; ambiguous fallback formats are rejected.
class ImportTableReader
  DELIMITERS = [CSV_OPTIONS.fetch(:col_sep), ';', ','].uniq.freeze

  # Opens the file with a header-compatible delimiter, preserving other CSV parsing options.
  # @param path [String] Uploaded spreadsheet path
  # @param headers [Hash] Required attribute names and accepted headings or patterns
  # @param labels [Hash] Readable column names for missing-header diagnostics
  # @param preferred_delimiters [Array<String>] Existing delimiters to try before fallback detection
  # @param expected_format [Symbol, nil] Import mode (:transcript or :edit_table) for wrong-file diagnostics
  # @return [Roo::Base] Workbook configured for the selected delimiter
  # @raise [Timecode::ImportFormatError] If the file targets the other importer or headers/delimiters are invalid
  def self.open(path, headers:, labels: headers, preferred_delimiters: [CSV_OPTIONS.fetch(:col_sep)], expected_format: nil)
    format_patterns = format_header_patterns if expected_format
    unless File.extname(path).casecmp?('.csv')
      workbook = Roo::Spreadsheet.open(path, csv_options: CSV_OPTIONS)
      if expected_format
        workbook.sheets.each do |name|
          check_format!(workbook.sheet(name).each.take(101), expected_format, format_patterns, sheet: name)
        end
      end
      return workbook
    end

    candidate = select_csv_candidate(path, headers, preferred_delimiters, expected_format)
    check_format!([candidate[:header]], expected_format, format_patterns) if candidate
    reject_headers(candidate, headers, labels) unless candidate && candidate[:score] == headers.size
    checked_sheet(candidate)
  end

  # Selects a preferred CSV interpretation, or an unambiguous alternative.
  # @param path [String] Uploaded CSV path
  # @param headers [Hash] Required heading patterns
  # @param preferred_delimiters [Array<String>] Delimiters tried before alternatives
  # @param expected_format [Symbol, nil] Whether column width should break ties for wrong-file detection
  # @return [Hash, nil] Selected candidate, or the closest header match for diagnostics
  # @raise [Timecode::ImportFormatError] If multiple alternative delimiters match
  private_class_method def self.select_csv_candidate(path, headers, preferred_delimiters, expected_format)
    candidates = []
    preferred_delimiters.each do |delimiter|
      candidate = csv_candidate(path, delimiter, headers)
      candidates << candidate if candidate
      return candidate if candidate && candidate[:score] == headers.size
    end
    alternatives = (DELIMITERS - preferred_delimiters).filter_map do |delimiter|
      csv_candidate(path, delimiter, headers)
    end
    matches = alternatives.select { |candidate| candidate[:score] == headers.size }
    raise Timecode::ImportFormatError, ImportValidation.issue('file.csv_ambiguous_delimiter') if matches.many?

    matches.first || (candidates + alternatives).max_by do |candidate|
      [candidate[:score], expected_format ? candidate[:columns] : 0]
    end
  end

  # Reuses importer-owned headings, requiring whole-cell matches for format detection.
  # @return [Hash{Symbol => Regexp}] Edit-table headings and the plain transcript heading
  private_class_method def self.format_header_patterns
    columns = %i[tape_number timecode speaker_designation transcript].index_with(nil)
    patterns = EditTableImport.header_patterns(columns, ignore_case: true)
    transcript = TranscriptSpreadsheetImport::HEADERS.transform_values { |pattern| /\A(?:#{pattern})\z/ }
    patterns.merge(
      timecode: Regexp.union(patterns[:timecode], transcript[:timecode]),
      speaker_designation: Regexp.union(patterns[:speaker_designation], transcript[:speaker]),
      plain_transcript: transcript[:transcript]
    )
  end

  # Rejects a recognizable file for the other importer before row-level validation.
  # @param rows [Array<Array<Object>>] Candidate header rows
  # @param expected_format [Symbol, nil] Selected import mode
  # @param patterns [Hash, nil] Translated heading patterns
  # @param location [Hash] Optional worksheet context
  # @return [void]
  # @raise [Timecode::ImportFormatError] If the headings identify the other file format
  private_class_method def self.check_format!(rows, expected_format, patterns, location = {})
    return unless expected_format

    fields, code = if expected_format == :transcript
                     [%i[timecode speaker_designation tape_number transcript], 'file.edit_table_in_transcript']
                   else
                     [%i[timecode speaker_designation plain_transcript], 'file.transcript_in_edit_table']
                   end
    rows.each do |row|
      cells = Array(row).map { |cell| cell.to_s.strip }
      # A tape column can indicate an incomplete edit table, so keep its missing-header diagnostics.
      next if expected_format == :edit_table && cells.grep(patterns[:tape_number]).any?

      matches = fields.map { |field| cells.grep(patterns.fetch(field)).first }
      next unless matches.all? && matches.uniq.size == fields.size

      raise Timecode::ImportFormatError, ImportValidation.issue(code, location: location)
    end
  end

  # Scores Roo's first matching header row, or its closest candidate within 101 rows.
  # A single cell matching multiple patterns must not count as separate columns.
  # @param path [String] CSV path
  # @param delimiter [String] Candidate column separator
  # @param headers [Hash] Required headings or patterns
  # @return [Hash, nil] Workbook and header score, or nil if CSV parsing fails
  private_class_method def self.csv_candidate(path, delimiter, headers)
    sheet = Roo::Spreadsheet.open(path, csv_options: CSV_OPTIONS.merge(col_sep: delimiter))
    scores = sheet.each.take(101).each_with_index.map do |row, index|
      {
        sheet: sheet, columns: row.reverse.drop_while(&:nil?).size, header: row,
        header_line: index + 1, delimiter: delimiter,
        score: headers.values.filter_map { |pattern| row.grep(pattern).first }.uniq.size,
        all_headers: headers.values.all? { |pattern| row.grep(pattern).any? }
      }
    end
    scores.find { |candidate| candidate[:all_headers] } ||
      scores.max_by { |candidate| candidate[:score] } || { sheet: sheet, columns: 0, score: 0 }
  rescue CSV::MalformedCSVError
    nil
  end

  # Checks whether data rows appear to use a different delimiter from the header.
  # In short rows without a separate timestamp cell, a timestamp revealed by parsing
  # the first cell with another delimiter is evidence that columns were collapsed.
  # Quoted punctuation and omitted trailing fields alone do not trigger this error.
  # @param candidate [Hash] Workbook, selected delimiter, header row, and expected column count
  # @return [Roo::CSV] Selected workbook if no delimiter inconsistency is detected
  # @raise [Timecode::ImportFormatError] If a data row appears to use another delimiter
  private_class_method def self.checked_sheet(candidate)
    candidate[:sheet].each.with_index(1) do |row, line|
      # Roo pads every row to the workbook width; ignore those trailing empty cells.
      row = row.reverse.drop_while(&:nil?).reverse
      next if line <= candidate[:header_line] || row.length >= candidate[:columns]
      next if row.any? { |cell| Timecode.canonical?(cell) }

      mixed = (DELIMITERS - [candidate[:delimiter]]).any? do |delimiter|
        parts = split_cell(row.first, delimiter)
        parts.size > 1 && parts.any? { |part| Timecode.canonical?(part.to_s.strip) }
      end
      next unless mixed

      raise Timecode::ImportFormatError, ImportValidation.issue(
        'file.csv_inconsistent_delimiter', location: { row: line }
      )
    end
    candidate[:sheet]
  end

  # Detects required headings joined by a second separator inside a header cell.
  # @param candidate [Hash] Closest CSV header interpretation
  # @param headers [Hash] Required headings or patterns
  # @return [Boolean] Whether a header cell combines multiple required headings
  private_class_method def self.mixed_headers?(candidate, headers)
    Array(candidate[:header]).any? do |cell|
      (DELIMITERS - [candidate[:delimiter]]).any? do |delimiter|
        parts = split_cell(cell, delimiter)
        headers.values.count { |pattern| parts.grep(pattern).any? } > 1
      end
    end
  end

  # Parses a potentially collapsed cell using CSV quoting rules rather than splitting characters.
  # @param cell [Object] Cell text to inspect
  # @param delimiter [String] Alternative column separator
  # @return [Array<String>] Parsed fields, or no fields when parsing fails
  private_class_method def self.split_cell(cell, delimiter)
    CSV.parse_line(cell.to_s, **CSV_OPTIONS.merge(col_sep: delimiter)) || []
  rescue CSV::MalformedCSVError
    []
  end

  # Retains specific missing-column diagnostics and adds guidance for unsplit CSV columns.
  # @param candidate [Hash, nil] Best readable CSV interpretation
  # @param headers [Hash] Required headings or patterns
  # @param labels [Hash] Readable column names
  # @return [void]
  # @raise [Timecode::ImportFormatError] Always, because no candidate matched all required columns
  private_class_method def self.reject_headers(candidate, headers, labels)
    raise Timecode::ImportFormatError, ImportValidation.issue('file.invalid_structure') unless candidate

    if mixed_headers?(candidate, headers)
      raise Timecode::ImportFormatError, ImportValidation.issue(
        'file.csv_inconsistent_delimiter', location: { row: candidate[:header_line] }
      )
    end
    issues = []
    begin
      ImportValidation.parse_table(candidate[:sheet], headers: headers, labels: labels)
    rescue Timecode::ImportFormatError => e
      issues = e.issues
    end
    issues.unshift(ImportValidation.issue('file.csv_delimiter')) if candidate[:columns] == 1 || issues.empty?
    raise Timecode::ImportFormatError, issues
  end
end
