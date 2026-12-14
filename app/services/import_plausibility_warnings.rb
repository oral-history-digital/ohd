# frozen_string_literal: true

# Reports unusually long segments and incomplete transcripts or translations without changing data.
# Call only after validating the uploaded rows and scoping tapes to the authorized interview.
class ImportPlausibilityWarnings
  LONG_SEGMENT_DURATION = 10 * 60
  MIN_FINAL_GAP = 10 * 60
  MIN_FINAL_GAP_RATIO = 0.2

  # Reports long segments and substantial gaps after the final subtitle cue.
  # Individual intervals can be checked even when the tape duration is unknown.
  # @param tape [Tape, nil] Authorized tape, with duration in seconds if known
  # @param rows [Array<Hash>] Validated canonical timestamps, durations, and source locations
  # @param subtitles [Boolean] Whether durations come from explicit subtitle cue ends
  # @param replacement [Symbol, nil] Replacement scope (:tape or :interview), or no replacement
  # @return [Array<Hash>] Non-blocking, structured warnings
  def self.for_tape(tape, rows, subtitles: false, replacement: nil)
    return [] if rows.empty?

    warnings = long_segment_warnings(tape, rows, subtitles)
    warnings += final_gap_warnings(tape, rows) if subtitles
    if replacement && warnings.any?
      warnings << ImportValidation.issue(
        "plausibility.replace_#{replacement}", location: { tape: tape&.number || rows.first[:tape_number] }
      )
    end
    warnings
  end

  # Checks tape order, timing, and missing translations in edit tables.
  # References-only uploads check tape order but skip timing and translation completeness.
  # @param interview [Interview] Authorized destination interview
  # @param rows [Array<Hash>] Validated edit-table rows
  # @param only_references [Boolean] Whether the upload only updates references
  # @return [Array<Hash>] Non-blocking tape-order, timing, and translation-completeness warnings
  def self.for_edit_table(interview, rows, only_references: false)
    located_rows = rows.each_with_index.map { |row, index| row.merge(location: { row: index + 2 }) }
    order_warnings = tape_order_warnings(located_rows)
    return order_warnings if only_references

    tapes = interview.tapes.index_by(&:number)
    warnings = located_rows.group_by { |row| row[:tape_number].to_i }.flat_map do |number, tape_rows|
      for_tape(tapes[number], tape_rows, replacement: :interview)
    end
    warnings + missing_translation_warnings(interview, located_rows) + order_warnings
  end

  # Reports only the first decrease in explicit tape numbers without changing row order.
  # @param rows [Array<Hash>] Validated rows with source locations
  # @return [Array<Hash>] One advisory warning, or none when tape numbers never decrease
  private_class_method def self.tape_order_warnings(rows)
    pair = rows.each_cons(2).find { |previous, row| row[:tape_number].to_i < previous[:tape_number].to_i }
    return [] unless pair

    previous, row = pair
    [ImportValidation.issue(
      'plausibility.tape_order',
      params: { previous: previous[:tape_number].to_i },
      location: row.fetch(:location).merge(tape: row[:tape_number].to_i)
    )]
  end

  # Groups missing translations by assigned language, showing at most ten source rows per warning.
  # Rows without original transcript text do not require a translation.
  # @param interview [Interview] Authorized interview with assigned translation languages
  # @param rows [Array<Hash>] Validated rows with source locations
  # @return [Array<Hash>] One non-blocking warning per incomplete language
  private_class_method def self.missing_translation_warnings(interview, rows)
    Language.where(code: interview.translation_alpha3s.compact).includes(:translations).filter_map do |language|
      missing = rows.select do |row|
        row[:transcript].present? && row["translation_#{language.code}".to_sym].blank?
      end
      next if missing.empty?

      ImportValidation.issue(
        'plausibility.missing_translations',
        params: { language: language.name.presence || language.code, count: missing.size,
                  rows: missing.first(10).map { |row| row.fetch(:location).fetch(:row) }.join(', ') }
      )
    end
  end

  # Warns above ten minutes, using source boundaries rather than spreadsheet-inferred durations.
  # @param tape [Tape, nil] Destination tape
  # @param rows [Array<Hash>] Validated rows in source order
  # @param subtitles [Boolean] Whether rows provide explicit cue durations
  # @return [Array<Hash>] Long interval warnings with source locations
  private_class_method def self.long_segment_warnings(tape, rows, subtitles)
    rows.each_with_index.filter_map do |row, index|
      following = rows[index + 1]

      start = position(row, false)
      finish = segment_end(row, following, tape, subtitles)
      next unless finish

      duration = (finish - start).round(3)
      next unless duration > LONG_SEGMENT_DURATION

      code = long_warning_code(subtitles, following)
      ImportValidation.issue(
        code,
        params: {
          position: Timecode.format_duration(start), end_position: Timecode.format_duration(finish),
          duration: Timecode.format_duration(duration)
        },
        location: row.fetch(:location).merge(tape: tape&.number || row[:tape_number]).compact
      )
    end
  end

  # Selects wording for an explicit cue, an interval between starts, or an inferred final duration.
  # @param subtitles [Boolean] Whether timing comes from a subtitle cue
  # @param following [Hash, nil] Next spreadsheet row, if present
  # @return [String] Warning translation code
  private_class_method def self.long_warning_code(subtitles, following)
    return 'plausibility.long_subtitle' if subtitles
    return 'plausibility.long_segment_gap' if following

    'plausibility.long_final_segment'
  end

  # Finds a cue's explicit end, the next segment start, or a known tape end.
  # @param row [Hash] Current row
  # @param following [Hash, nil] Next row for the same tape
  # @param tape [Tape, nil] Destination tape
  # @param subtitles [Boolean] Whether durations describe explicit subtitle ends
  # @return [Numeric, nil] End position, or nil when the final spreadsheet boundary is unknown
  private_class_method def self.segment_end(row, following, tape, subtitles)
    return position(row, true) if subtitles
    return position(following, false) if following

    tape.duration if tape&.duration&.positive?
  end

  # Warns when the final subtitle end leaves at least ten minutes and twenty percent of the tape.
  # @param tape [Tape, nil] Destination tape
  # @param rows [Array<Hash>] Validated rows
  # @return [Array<Hash>] Final-gap warning, or no warning without a known substantial gap
  private_class_method def self.final_gap_warnings(tape, rows)
    return [] unless tape&.duration&.positive?

    row = rows.max_by { |candidate| position(candidate, true) }
    final_position = position(row, true)
    gap = (tape.duration - final_position).round(3)
    return [] if gap < MIN_FINAL_GAP || gap < tape.duration * MIN_FINAL_GAP_RATIO

    [ImportValidation.issue(
      'plausibility.final_end_gap',
      params: {
        position: Timecode.format_duration(final_position),
        tape_end: Timecode.format_duration(tape.duration), gap: Timecode.format_duration(gap)
      },
      location: row.fetch(:location).merge(tape: tape.number)
    )]
  end

  # Uses the source cue duration only when it represents an explicit end timestamp.
  # @param row [Hash] Validated timestamp and optional subtitle duration
  # @param subtitles [Boolean] Whether the row is a subtitle cue
  # @return [Numeric] Source start or end position in seconds
  private_class_method def self.position(row, subtitles)
    Timecode.new(row.fetch(:timecode).dup).time + (subtitles ? row.fetch(:duration) : 0)
  end
end
