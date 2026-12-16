# frozen_string_literal: true

# Opens import spreadsheets and selects CSV delimiters using distinct required header cells.
# Existing preferred formats take precedence; ambiguous fallback formats are rejected.
class ImportTableReader
  DELIMITERS = [CSV_OPTIONS.fetch(:col_sep), ';', ','].uniq.freeze

  # Opens the file with a header-compatible delimiter, preserving other CSV parsing options.
  # @param path [String] Uploaded spreadsheet path
  # @param headers [Hash] Required attribute names and accepted headings or patterns
  # @param labels [Hash] Readable column names for missing-header diagnostics
  # @param preferred_delimiters [Array<String>] Existing delimiters to try before fallback detection
  # @return [Roo::Base] Workbook configured for the selected delimiter
  # @raise [Timecode::ImportFormatError] If CSV headers or delimiters cannot be identified safely
  def self.open(path, headers:, labels: headers, preferred_delimiters: [CSV_OPTIONS.fetch(:col_sep)])
    return Roo::Spreadsheet.open(path, csv_options: CSV_OPTIONS) unless File.extname(path).casecmp?('.csv')

    candidates = []
    preferred_delimiters.each do |delimiter|
      candidate = csv_candidate(path, delimiter, headers)
      candidates << candidate if candidate
      return checked_sheet(candidate) if candidate && candidate[:score] == headers.size
    end
    alternatives = (DELIMITERS - preferred_delimiters).filter_map do |delimiter|
      csv_candidate(path, delimiter, headers)
    end
    matches = alternatives.select { |candidate| candidate[:score] == headers.size }
    raise Timecode::ImportFormatError, ImportValidation.issue('file.csv_ambiguous_delimiter') if matches.many?
    return checked_sheet(matches.first) if matches.one?

    reject_headers((candidates + alternatives).max_by { |candidate| candidate[:score] }, headers, labels)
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
