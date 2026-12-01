require 'test_helper'

# Covers completeness heuristics and their non-blocking, interview-scoped behavior.
class ImportPlausibilityWarningsTest < ActiveSupport::TestCase
  test 'warns about the last spreadsheet start ignoring its inferred duration' do
    tape = Tape.new(number: 2, duration: 3600)
    rows = [{ timecode: '00:05:00.000', duration: 3300, location: { row: 3 } }]
    warnings = ImportPlausibilityWarnings.for_tape(tape, rows, replacement: :tape)

    assert_equal %w[plausibility.final_start_gap plausibility.replace_tape], warnings.pluck(:code)
    assert_equal({ position: '00:05:00.000', tape_end: '01:00:00.000', gap: '00:55:00.000' }, warnings.first[:params])
    assert_equal({ row: 3, tape: 2 }, warnings.first[:location])
    assert_equal ['plausibility.final_start_gap'], ImportPlausibilityWarnings.for_tape(tape, rows).pluck(:code)
  end

  test 'requires both gap thresholds and warns at their boundaries' do
    rows = [{ timecode: '00:40:00.000', location: { row: 2 } }]
    assert_equal 1, ImportPlausibilityWarnings.for_tape(Tape.new(number: 1, duration: 3000), rows).size
    assert_empty ImportPlausibilityWarnings.for_tape(Tape.new(number: 1, duration: 2999), rows)
    # A large relative gap must still reach ten minutes.
    rows.first[:timecode] = '00:05:01.000'
    assert_empty ImportPlausibilityWarnings.for_tape(Tape.new(number: 1, duration: 900), rows)
    # Ten minutes is below 20 percent of this tape, despite reaching the absolute threshold.
    rows.first[:timecode] = '00:50:00.000'
    assert_empty ImportPlausibilityWarnings.for_tape(Tape.new(number: 1, duration: 3600), rows)
  end

  test 'skips unknown zero or already reached tape ends and empty uploads' do
    rows = [{ timecode: '01:00:00.000', location: {} }]
    [nil, 0, 3600, 1800].each do |duration|
      assert_empty ImportPlausibilityWarnings.for_tape(Tape.new(duration: duration), rows)
    end
    assert_empty ImportPlausibilityWarnings.for_tape(nil, rows)
    assert_empty ImportPlausibilityWarnings.for_tape(Tape.new(duration: 3600), [])
  end

  test 'uses the latest subtitle end including overlapping cues' do
    tape = Tape.new(number: 1, duration: 3600)
    rows = [
      { timecode: '00:00:00.000', duration: 3600, location: { line: 3 } },
      { timecode: '00:01:00.000', duration: 10, location: { line: 6 } }
    ]
    assert_empty ImportPlausibilityWarnings.for_tape(tape, rows, subtitles: true)
    rows.first[:duration] = 120
    warning = ImportPlausibilityWarnings.for_tape(tape, rows, subtitles: true).sole
    assert_equal 'plausibility.final_end_gap', warning[:code]
    assert_equal '00:02:00.000', warning[:params][:position]
    assert_equal({ line: 3, tape: 1 }, warning[:location])
  end

  test 'edit-table warnings stay within uploaded tapes belonging to the interview' do
    interview = Struct.new(:tapes).new([
      Tape.new(number: 1, duration: 3600),
      Tape.new(number: 2, duration: 300)
    ])
    rows = [1, 2, 3].map { |number| { tape_number: number, timecode: '00:05:00.000' } }
    warnings = ImportPlausibilityWarnings.for_edit_table(interview, rows)
    assert_equal %w[plausibility.final_start_gap plausibility.replace_interview], warnings.pluck(:code)
    assert warnings.all? { |warning| warning[:location][:tape] == 1 }
    assert_empty ImportPlausibilityWarnings.for_edit_table(interview, rows, only_references: true)
  end
end
