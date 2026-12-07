# Validates one tape's spreadsheet rows before replacing or updating its segments.
class TranscriptSpreadsheetImport
  # Temporary storage limit imposed by segments.duration (DECIMAL(5,2)).
  MAX_FINAL_SEGMENT_DURATION = 999.99

  EXTENSIONS = %w[ods xlsx xlsm xls xlm csv].freeze
  HEADERS = {
    timecode: /^Timecode|In$/i,
    transcript: /^Trans[k|c]ript|Translation|Übersetzung$/i,
    speaker: /^Speaker|Sprecher$/i
  }.freeze

  HEADER_LABELS = {
    timecode: 'Timecode / In',
    transcript: 'Transkript / Transcript / Translation / Übersetzung',
    speaker: 'Speaker / Sprecher'
  }.freeze

  # @param tape [Tape] Tape scoped to the upload's interview
  # @param locale [String] Transcript locale
  # @param options [Hash] Format, replacement, and speaker settings
  def initialize(tape, locale, options)
    @tape = tape
    @locale = locale
    @options = options
  end

  # Imports validated rows and rolls back all changes when a write fails.
  #
  # @param file_path [String] Path to the uploaded spreadsheet
  # @return [void]
  # @raise [Timecode::ImportFormatError] If an input timestamp cannot be imported
  def call(file_path)
    rows = validate!(file_path)
    TranscriptSegmentImport.new(@tape, @locale, @options).call(rows)
  end

  # Parses and checks the file and segment targets without writing to the database.
  #
  # @param file_path [String] Uploaded spreadsheet path
  # @return [Array<Hash>] Validated rows with durations and matching segments
  # @raise [Timecode::ImportFormatError] If timestamps, targets, or the inferred final duration are invalid
  def validate!(file_path)
    rows = parse_rows(file_path)
    if rows.empty?
      raise Timecode::ImportFormatError.new(ImportValidation.issue('spreadsheet.empty'))
    end

    tape_end = Timecode.new(@tape.duration).time
    rows.each_with_index do |row, index|
      next_time = rows[index + 1]&.fetch(:time) || tape_end
      row[:duration] = next_time - row[:time]
    end
    validate_final_duration!(rows.last, tape_end)
    TranscriptSegmentImport.new(@tape, @locale, @options).validate!(rows)
  end

  private

  # Rejects an inferred final duration that cannot fit in the current database column.
  # Millisecond rounding avoids false positives from floating-point subtraction at the limit.
  # @param row [Hash] Last parsed row with calculated duration and source location
  # @param tape_end [Numeric] Stored tape end in seconds
  # @return [void]
  # @raise [Timecode::ImportFormatError] If a known tape end implies an oversized final segment
  def validate_final_duration!(row, tape_end)
    return unless @tape.duration&.positive? && row[:duration].round(3) > MAX_FINAL_SEGMENT_DURATION

    raise Timecode::ImportFormatError, ImportValidation.issue(
      'duration.final_segment_too_long',
      params: {
        value: row[:original], duration: Timecode.format_duration(row[:duration]),
        tape_end: Timecode.format_duration(tape_end), maximum: MAX_FINAL_SEGMENT_DURATION
      },
      location: row[:location]
    )
  end

  # Trims surrounding whitespace, then parses and checks each worksheet for this tape.
  # CSV locations omit Roo's synthetic worksheet name because CSV files have no sheets.
  #
  # @param file_path [String] Path to the uploaded spreadsheet
  # @return [Array<Hash>] Rows with canonical timecodes and their source locations
  def parse_rows(file_path)
    workbook = ImportTableReader.open(file_path, headers: HEADERS, labels: HEADER_LABELS)
    rows = []
    errors = []
    previous = nil
    workbook.each_with_pagename do |name, sheet|
      context = workbook.is_a?(Roo::CSV) ? {} : { sheet: name }
      parsed = ImportValidation.parse_table(sheet, headers: HEADERS, labels: HEADER_LABELS, location: context)
      parsed.each.with_index(sheet.header_line + 1) do |row, line|
        location = { row: line, field: 'timecode' }
        location[:sheet] = name unless workbook.is_a?(Roo::CSV)
        raw = row[:timecode]
        original = raw
        value = raw.is_a?(String) ? raw.strip : raw
        begin
          timecode = Timecode.parse_import(value, frame_rate: @options[:frame_rate])
        rescue Timecode::ImportFormatError => e
          errors.concat(ImportValidation.contextualize(e.issues, value: raw, location: location))
          next
        end

        if previous && ([timecode.length, timecode] <=> [previous.length, previous]).negative?
          # Only the hour field varies in width, so compare width before digits.
          errors << ImportValidation.issue('timecode.out_of_order', params: { value: raw, previous: previous }, location: location)
        end

        previous = timecode
        rows << row.merge(timecode: timecode, time: Timecode.parse_timecode(timecode.dup), location: location,
                          original: original)
      end
    end

    raise Timecode::ImportFormatError.new(errors) if errors.any?

    rows
  end
end
