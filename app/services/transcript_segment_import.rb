# Applies validated transcript rows to one tape in a single transaction.
class TranscriptSegmentImport
  # Storage limit imposed by segments.duration (DECIMAL(8,3)).
  MAX_SEGMENT_DURATION = 99_999.999
  # Tape durations are stored as whole seconds, so allow for metadata rounding.
  TAPE_END_TOLERANCE = 1

  # @param tape [Tape] Destination tape scoped to the upload's interview
  # @param locale [String] Transcript locale
  # @param options [Hash] Replacement and speaker settings
  def initialize(tape, locale, options)
    @tape = tape
    @interview = tape.interview
    @locale = locale
    @options = options
  end

  # @param rows [Array<Hash>] Validated start timecodes, durations, text, and source locations
  # @return [void]
  # @raise [Timecode::ImportFormatError] If timing is invalid or timecodes cannot be matched or saved
  def call(rows)
    @interview.with_lock(requires_new: true) do
      rows = validate!(rows)
      (@options[:contributions_attributes] || {}).each_value do |attributes|
        @interview.contributions.find(attributes[:id]).update!(speaker_designation: attributes[:speaker_designation])
      end
      @tape.segments.each(&:destroy!) if @options[:delete_existing]

      rows.each do |row|
        speaker_id = row[:speaker_id]
        segment = row[:segment] || @tape.segments.build(interview_id: @interview.id, timecode: row[:timecode])
        if @options[:update_only_speakers] && speaker_id
          segment.update!(speaker_id: speaker_id)
        else
          attributes = { text: row[:transcript] || '', locale: @locale, speaker_id: speaker_id }
          attributes[:duration] = row[:duration] if row[:duration]&.positive?
          segment.update!(attributes)
        end
      rescue ActiveRecord::RecordInvalid => e
        raise unless e.record.errors[:timecode].any?

        raise Timecode::ImportFormatError.new(ImportValidation.issue(
          'timecode.save_failed', params: { value: row[:original] }, location: row[:location]
        ))
      end
    end
  end

  # Resolves speakers and existing targets without saving or deleting records.
  #
  # @param rows [Array<Hash>] Parsed transcript rows
  # @return [Array<Hash>] Copies of the rows with speaker IDs and update targets
  # @raise [Timecode::ImportFormatError] If timecodes are ambiguous or timing exceeds storage or tape boundaries
  def validate!(rows)
    rows = rows.map { |row| row.except(:segment, :speaker_id) }
    speakers = TranscriptImportContributions.resolve(@interview, @options[:contributions_attributes])
    speakers_by_designation = speakers.select { |speaker| speaker.speaker_designation.present? }
                                      .group_by(&:speaker_designation)
    rows.each do |row|
      row[:speaker_id] = speakers_by_designation.fetch(row[:speaker], []).first&.person_id
    end
    errors = rows.flat_map { |row| [duration_issue(row), tape_boundary_issue(row)].compact }
    raise Timecode::ImportFormatError, errors if errors.any?

    match_segments(rows)
    rows
  end

  private

  # Checks only durations the writer will save, preserving the inferred final-segment explanation.
  # @param row [Hash] Row with resolved speaker and duration
  # @return [Hash, nil] Storage-limit issue, or nil when the duration is supported or omitted
  def duration_issue(row)
    return if @options[:update_only_speakers] && row[:speaker_id]
    # Millisecond rounding avoids floating-point subtraction errors at the limit.
    return unless row[:duration] && row[:duration].round(3) > MAX_SEGMENT_DURATION

    params = {
      value: row[:original], duration: Timecode.format_duration(row[:duration]), maximum: MAX_SEGMENT_DURATION
    }
    params[:tape_end] = Timecode.format_duration(row[:tape_end]) if row[:tape_end]
    ImportValidation.issue(
      row[:tape_end] ? 'duration.final_segment_too_long' : 'duration.segment_too_long',
      params: params, location: row[:location]
    )
  end

  # Checks source starts and saved ends against a positive tape duration, allowing one second for rounding.
  # @param row [Hash] Row with canonical start and optional duration
  # @return [Hash, nil] Tape-boundary issue, or nil when timing fits or the tape end is unknown
  def tape_boundary_issue(row)
    return unless @tape.duration&.positive?

    start = Timecode.new(row.fetch(:timecode).dup).time
    finish = start + (row[:duration] || 0)
    past_start = (start - @tape.duration).round(3) > TAPE_END_TOLERANCE
    past_end = !(@options[:update_only_speakers] && row[:speaker_id]) &&
               (finish - @tape.duration).round(3) > TAPE_END_TOLERANCE
    return unless past_start || past_end

    ImportValidation.issue(
      past_start ? 'timecode.after_tape_end' : 'duration.end_after_tape_end',
      params: { value: row[:original], position: Timecode.format_duration(past_start ? start : finish),
                tape_end: Timecode.format_duration(@tape.duration), tolerance: TAPE_END_TOLERANCE },
      location: row[:location]
    )
  end

  # Rejects repeated upload timestamps and resolves update targets by timecode alone.
  # Replacement ignores old segments but still requires unique timestamps in the file.
  # @param rows [Array<Hash>] Parsed rows with resolved speakers and source locations
  # @return [void]
  # @raise [Timecode::ImportFormatError] If upload rows repeat a timestamp or stored targets are duplicated
  def match_segments(rows)
    by_timecode = rows.group_by { |row| row[:timecode] }
    existing = if @options[:delete_existing]
                 {}
               else
                 @tape.segments.where(interview_id: @interview.id, timecode: by_timecode.keys).group_by(&:timecode)
               end
    errors = ImportValidation.duplicate_timecode_issues(rows)

    by_timecode.each do |timecode, matching_rows|
      next unless matching_rows.one?

      row = matching_rows.first
      candidates = existing.fetch(timecode, [])
      if candidates.size > 1
        errors << ImportValidation.issue(
          'segment.duplicate_existing',
          params: { value: row[:original], count: candidates.size, timecode: timecode },
          location: row[:location]
        )
      else
        row[:segment] = candidates.first
      end
    end

    raise Timecode::ImportFormatError.new(errors) if errors.any?
  end
end
