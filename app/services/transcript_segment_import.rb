# Applies validated transcript rows to one tape in a single transaction.
class TranscriptSegmentImport
  # Temporary storage limit imposed by segments.duration (DECIMAL(5,2)).
  MAX_SEGMENT_DURATION = 999.99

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
  # @raise [Timecode::ImportFormatError] If timing exceeds storage limits or timecodes cannot be matched or saved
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
  # @raise [Timecode::ImportFormatError] If timecodes are ambiguous or a saved duration exceeds the storage limit
  def validate!(rows)
    rows = rows.map { |row| row.except(:segment, :speaker_id) }
    speakers = TranscriptImportContributions.resolve(@interview, @options[:contributions_attributes])
    speakers_by_designation = speakers.select { |speaker| speaker.speaker_designation.present? }
                                      .group_by(&:speaker_designation)
    rows.each do |row|
      row[:speaker_id] = speakers_by_designation.fetch(row[:speaker], []).first&.person_id
    end
    validate_durations!(rows)
    match_segments(rows)
    rows
  end

  private

  # Reports every oversized duration before writing, preserving source row or line context.
  # Speaker-only updates skip this check only when they will not write a duration.
  # @param rows [Array<Hash>] Rows with resolved speakers, durations, and optional inferred tape end
  # @return [void]
  # @raise [Timecode::ImportFormatError] If any duration to be saved exceeds the current database limit
  def validate_durations!(rows)
    errors = rows.filter_map do |row|
      next if @options[:update_only_speakers] && row[:speaker_id]
      # Millisecond rounding avoids floating-point subtraction errors at the limit.
      next unless row[:duration] && row[:duration].round(3) > MAX_SEGMENT_DURATION

      params = {
        value: row[:original], duration: Timecode.format_duration(row[:duration]), maximum: MAX_SEGMENT_DURATION
      }
      params[:tape_end] = Timecode.format_duration(row[:tape_end]) if row[:tape_end]
      ImportValidation.issue(
        row[:tape_end] ? 'duration.final_segment_too_long' : 'duration.segment_too_long',
        params: params, location: row[:location]
      )
    end
    raise Timecode::ImportFormatError, errors if errors.any?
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
