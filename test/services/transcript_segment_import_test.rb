require 'test_helper'

# Covers the shared duration checks used by spreadsheet and subtitle imports.
class TranscriptSegmentImportTest < ActiveSupport::TestCase
  setup do
    @interview = Project.find_by!(shortname: 'test').interviews.first
    @tape = @interview.tapes.first
    @importer = TranscriptSegmentImport.new(@tape, 'eng', delete_existing: true)
  end

  test 'collects every oversized duration with its original source location' do
    rows = [import_row('01:00:00.000', 100_800, 3), import_row('02:00:00.000', 104_400, 7)]
    error = assert_raises(Timecode::ImportFormatError) { @importer.validate!(rows) }
    assert_equal ['duration.segment_too_long'] * 2, error.issues.pluck(:code)
    assert_equal [3, 7], error.issues.map { |issue| issue[:location][:line] }
    assert_equal %w[28:00:00.000 29:00:00.000], error.issues.map { |issue| issue[:params][:duration] }
  end

  test 'accepts the exact limit including floating point subtraction and rejects an extra millisecond' do
    assert_equal 1, @importer.validate!([import_row('01:00:00.000', 99_999.999, 3)]).size
    assert_equal 1, @importer.validate!([import_row('01:00:00.000', 100_800 - 800.001, 3)]).size
    assert_raises(Timecode::ImportFormatError) do
      @importer.validate!([import_row('01:00:00.000', 100_000, 3)])
    end
  end

  test 'saving durations above the old limit preserves all three decimal places' do
    @importer.call([import_row('01:00:00.000', 3600.123, 3)])
    assert_equal BigDecimal('3600.123'), @tape.segments.reload.sole.duration
  end

  test 'durations omitted by the writer do not trigger the limit' do
    [nil, 0, -1].each do |duration|
      assert_equal 1, @importer.validate!([import_row('01:00:00.000', duration, 3)]).size
    end
  end

  test 'speaker-only updates skip duration validation only when a speaker is resolved' do
    contribution = @interview.contributions.first
    contribution.update!(speaker_designation: 'KNOWN')
    segment = @tape.segments.first
    segment.update!(duration: 15)
    original_duration = segment.duration
    importer = TranscriptSegmentImport.new(@tape, 'eng', update_only_speakers: true)
    row = import_row(segment.timecode, 100_800, 3).merge(speaker: 'KNOWN')
    importer.call([row])
    assert_equal contribution.person_id, segment.reload.speaker_id
    assert_equal original_duration, segment.duration

    assert_raises(Timecode::ImportFormatError) do
      importer.validate!([row.merge(speaker: 'UNMAPPED')])
    end
  end

  test 'known tape boundaries allow one second but reject an additional millisecond' do
    @tape.duration = 1200
    @tape.save!
    assert_equal 1, @importer.validate!([import_row('00:20:01.000', nil, 3)]).size
    error = assert_raises(Timecode::ImportFormatError) do
      @importer.validate!([import_row('00:20:01.001', nil, 3)])
    end
    assert_equal 'timecode.after_tape_end', error.issues.sole[:code]
    assert_equal 1, @importer.validate!([import_row('00:19:00.000', 61, 3)]).size
    error = assert_raises(Timecode::ImportFormatError) do
      @importer.validate!([import_row('00:19:00.000', 61.001, 3)])
    end
    assert_equal 'duration.end_after_tape_end', error.issues.sole[:code]
    assert_equal '00:20:01.001', error.issues.sole[:params][:position]
  end

  test 'unknown tape duration cannot block timestamps beyond a tape end' do
    [nil, 0].each do |duration|
      @tape.duration = duration
      @tape.save!
      assert_equal 1, @importer.validate!([import_row('50:00:00.000', 10, 3)]).size
    end
  end

  private

  # Builds a row matching the subtitle reader's validated timing output.
  # @param timecode [String] Canonical start timestamp
  # @param duration [Numeric, nil] Segment duration in seconds
  # @param line [Integer] Source timing line
  # @return [Hash] Import row with source context
  def import_row(timecode, duration, line)
    { timecode: timecode, duration: duration, original: timecode, location: { line: line }, transcript: 'Text' }
  end
end
