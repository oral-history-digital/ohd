# Applies validated transcript rows to one tape in a single transaction.
class TranscriptSegmentImport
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
  # @raise [Timecode::ImportFormatError] If a timecode cannot be matched or saved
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

        raise Timecode::ImportFormatError,
              "#{row[:location]}: start timecode #{row[:original]}. #{e.record.errors[:timecode].join('. ')}"
      end
    end
  end

  # Resolves speakers and existing targets without saving or deleting records.
  #
  # @param rows [Array<Hash>] Parsed transcript rows
  # @return [Array<Hash>] Copies of the rows with speaker IDs and update targets
  # @raise [Timecode::ImportFormatError] If a timestamp repeats in the upload or stored tape
  def validate!(rows)
    rows = rows.map { |row| row.except(:segment, :speaker_id) }
    speakers = TranscriptImportContributions.resolve(@interview, @options[:contributions_attributes])
    speakers_by_designation = speakers.select { |speaker| speaker.speaker_designation.present? }
                                      .group_by(&:speaker_designation)
    rows.each do |row|
      row[:speaker_id] = speakers_by_designation.fetch(row[:speaker], []).first&.person_id
    end
    match_segments(rows)
    rows
  end

  private

  # Requires unique upload timestamps and resolves existing targets by timecode alone.
  # Replacement ignores stored duplicates but still rejects duplicate upload rows.
  # @param rows [Array<Hash>] Parsed rows with resolved speakers and source locations
  # @return [void]
  # @raise [Timecode::ImportFormatError] If a timestamp repeats in the upload or stored tape
  def match_segments(rows)
    by_timecode = rows.group_by { |row| row[:timecode] }
    existing = if @options[:delete_existing]
                 {}
               else
                 @tape.segments.where(interview_id: @interview.id, timecode: by_timecode.keys).group_by(&:timecode)
               end
    errors = []
    guidance = 'Timecodes must be different, even when speakers talk simultaneously. ' \
               'Please adjust one of the identical timecodes by a few milliseconds.'

    by_timecode.each do |timecode, matching_rows|
      candidates = existing.fetch(timecode, [])
      if matching_rows.size > 1
        matching_rows.each do |row|
          errors << "#{row[:location]}: timecode #{row[:original]} occurs #{matching_rows.size} times " \
                    "in the uploaded file for this tape. #{guidance}"
        end
      elsif candidates.size > 1
        row = matching_rows.first
        errors << "#{row[:location]}: the existing transcript contains #{candidates.size} segments " \
                  "with timecode #{timecode} for this tape. #{guidance}"
      else
        matching_rows.first[:segment] = candidates.first
      end
    end

    raise Timecode::ImportFormatError, errors.join("\n") if errors.any?
  end
end
