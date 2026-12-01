# frozen_string_literal: true

# Reports potentially partial transcripts without blocking imports or changing data.
# Call only after validating the uploaded rows and scoping tapes to the authorized interview.
class ImportPlausibilityWarnings
  MIN_FINAL_GAP = 10 * 60
  MIN_FINAL_GAP_RATIO = 0.2

  # Compares the final start timestamp (or latest subtitle end) with a known tape end.
  # Both thresholds must be reached; spreadsheet durations inferred from tape end are ignored.
  # @param tape [Tape, nil] Authorized tape, with duration in seconds if known
  # @param rows [Array<Hash>] Validated canonical timestamps, durations, and source locations
  # @param subtitles [Boolean] Whether durations come from explicit subtitle cue ends
  # @param replacement [Symbol, nil] Replacement scope (:tape or :interview), or no replacement
  # @return [Array<Hash>] Non-blocking, structured warnings
  def self.for_tape(tape, rows, subtitles: false, replacement: nil)
    return [] unless tape&.duration&.positive? && rows.any?

    row = rows.max_by { |candidate| position(candidate, subtitles) }
    final_position = position(row, subtitles)
    gap = tape.duration - final_position
    return [] if gap < MIN_FINAL_GAP || gap < tape.duration * MIN_FINAL_GAP_RATIO

    warnings = [ImportValidation.issue(
      subtitles ? 'plausibility.final_end_gap' : 'plausibility.final_start_gap',
      params: {
        position: Timecode.format_duration(final_position),
        tape_end: Timecode.format_duration(tape.duration),
        gap: Timecode.format_duration(gap)
      },
      location: row.fetch(:location).merge(tape: tape.number)
    )]
    if replacement
      warnings << ImportValidation.issue("plausibility.replace_#{replacement}", location: { tape: tape.number })
    end
    warnings
  end

  # Checks each uploaded tape against existing durations before a full edit-table replacement.
  # Sparse references-only uploads and tapes without known durations cannot imply completeness.
  # @param interview [Interview] Authorized destination interview
  # @param rows [Array<Hash>] Validated edit-table rows
  # @param only_references [Boolean] Whether the upload only updates references
  # @return [Array<Hash>] Non-blocking warnings for tapes represented in the file
  def self.for_edit_table(interview, rows, only_references: false)
    return [] if only_references

    tapes = interview.tapes.index_by(&:number)
    located_rows = rows.each_with_index.map { |row, index| row.merge(location: { row: index + 2 }) }
    located_rows.group_by { |row| row[:tape_number].to_i }.flat_map do |number, tape_rows|
      for_tape(tapes[number], tape_rows, replacement: :interview)
    end
  end

  # Uses the source cue duration only when it represents an explicit end timestamp.
  # @param row [Hash] Validated timestamp and optional subtitle duration
  # @param subtitles [Boolean] Whether the row is a subtitle cue
  # @return [Numeric] Source start or end position in seconds
  private_class_method def self.position(row, subtitles)
    Timecode.new(row.fetch(:timecode).dup).time + (subtitles ? row.fetch(:duration) : 0)
  end
end
