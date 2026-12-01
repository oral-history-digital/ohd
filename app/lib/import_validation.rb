# Builds JSON-compatible validation issues without rendering user-facing text.
module ImportValidation
  # @param code [String] Stable issue identifier
  # @param params [Hash] Translation interpolation values
  # @param location [Hash] Source sheet, row, line, tape, or field
  # @return [Hash] Structured validation issue
  def self.issue(code, params: {}, location: {})
    { code: code, params: params, location: location }
  end

  # Parses a table using Roo's existing header search and reports missing columns.
  # Uses the closest header candidate within Roo's first 101 searched rows.
  # @param sheet [Roo::Base] Worksheet to parse
  # @param headers [Hash] Attribute names mapped to accepted column names or patterns
  # @param labels [Hash] Human-readable accepted column names
  # @param location [Hash] Optional worksheet context
  # @return [Array<Hash>] Parsed data rows
  # @raise [Timecode::ImportFormatError] If required column headings are missing
  def self.parse_table(sheet, headers:, labels: headers, location: {})
    sheet.parse(headers)
  rescue Roo::HeaderRowNotFoundError
    candidates = sheet.each.take(101)
    closest = candidates.max_by { |row| headers.values.count { |pattern| row.grep(pattern).any? } } || []
    missing = headers.reject { |_key, pattern| closest.grep(pattern).any? }
    issues = missing.map do |key, _pattern|
      issue('file.missing_header', params: { column: labels.fetch(key) }, location: location)
    end
    raise Timecode::ImportFormatError, issues
  end

  # Reports repeated canonical timecodes within each tape, irrespective of speaker.
  # @param rows [Array<Hash>] Parsed rows with timecode, original value, location, and optional tape number
  # @return [Array<Hash>] One diagnostic per repeated upload row
  def self.duplicate_timecode_issues(rows)
    rows.group_by { |row| [row[:tape_number].to_s, row[:timecode]] }.values.flat_map do |matching_rows|
      next [] if matching_rows.one?

      matching_rows.map do |row|
        issue(
          'segment.ambiguous',
          params: { value: row[:original], count: matching_rows.size, timecode: row[:timecode] },
          location: row[:location]
        )
      end
    end
  end

  # Adds source context to parser issues while retaining their specific codes.
  #
  # @param issues [Array<Hash>] Parser issues
  # @param value [Object] Original source value
  # @param location [Hash] Source location
  # @return [Array<Hash>] Contextualized copies of the issues
  def self.contextualize(issues, value:, location:)
    issues.map do |issue|
      issue.merge(
        params: issue[:params].merge(value: value),
        location: issue[:location].merge(location)
      )
    end
  end
end
