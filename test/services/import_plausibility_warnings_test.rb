require 'test_helper'

# Covers completeness heuristics and their non-blocking, interview-scoped behavior.
class ImportPlausibilityWarningsTest < ActiveSupport::TestCase
  test 'warns about the last spreadsheet start ignoring its inferred duration' do
    tape = Tape.new(number: 2, duration: 3600)
    rows = [{ timecode: '00:05:00.000', duration: 3300, location: { row: 3 } }]
    warnings = ImportPlausibilityWarnings.for_tape(tape, rows, replacement: :tape)

    assert_equal %w[plausibility.long_final_segment plausibility.replace_tape], warnings.pluck(:code)
    assert_equal({ position: '00:05:00.000', end_position: '01:00:00.000', duration: '00:55:00.000' }, warnings.first[:params])
    assert_equal({ row: 3, tape: 2 }, warnings.first[:location])
    assert_equal ['plausibility.long_final_segment'], ImportPlausibilityWarnings.for_tape(tape, rows).pluck(:code)
  end

  test 'final spreadsheet duration must exceed ten minutes regardless of tape length' do
    rows = [{ timecode: '00:40:00.000', location: { row: 2 } }]
    assert_empty ImportPlausibilityWarnings.for_tape(Tape.new(number: 1, duration: 3000), rows)
    warning = ImportPlausibilityWarnings.for_tape(Tape.new(number: 1, duration: 3001), rows).sole
    assert_equal 'plausibility.long_final_segment', warning[:code]
    rows.first[:timecode] = '01:49:59.999'
    warning = ImportPlausibilityWarnings.for_tape(Tape.new(number: 1, duration: 7200), rows).sole
    assert_equal '00:10:00.001', warning[:params][:duration]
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
    warnings = ImportPlausibilityWarnings.for_tape(tape, rows, subtitles: true)
    assert_equal ['plausibility.long_subtitle'], warnings.pluck(:code)
    rows.first[:duration] = 120
    warning = ImportPlausibilityWarnings.for_tape(tape, rows, subtitles: true).sole
    assert_equal 'plausibility.final_end_gap', warning[:code]
    assert_equal '00:02:00.000', warning[:params][:position]
    assert_equal({ line: 3, tape: 1 }, warning[:location])
  end

  test 'edit-table warnings stay within uploaded tapes belonging to the interview' do
    interview = Struct.new(:tapes, :translation_alpha3s).new([
      Tape.new(number: 1, duration: 3600),
      Tape.new(number: 2, duration: 300)
    ], [])
    rows = [1, 2, 3].map { |number| { tape_number: number, timecode: '00:05:00.000' } }
    warnings = ImportPlausibilityWarnings.for_edit_table(interview, rows)
    assert_equal %w[plausibility.long_final_segment plausibility.replace_interview], warnings.pluck(:code)
    assert warnings.all? { |warning| warning[:location][:tape] == 1 }
    assert_empty ImportPlausibilityWarnings.for_edit_table(interview, rows, only_references: true)
  end

  test 'spreadsheet interval warnings use the next timestamp even without a tape duration' do
    tape = Tape.new(number: 1)
    rows = [
      { timecode: '00:00:00.000', duration: 5000, location: { row: 2 } },
      { timecode: '00:10:00.000', location: { row: 3 } }
    ]
    assert_empty ImportPlausibilityWarnings.for_tape(tape, rows)
    rows.last[:timecode] = '00:10:00.001'
    warning = ImportPlausibilityWarnings.for_tape(tape, rows).sole
    assert_equal 'plausibility.long_segment_gap', warning[:code]
    assert_equal '00:10:00.001', warning[:params][:duration]
    assert_equal({ row: 2, tape: 1 }, warning[:location])
  end

  test 'subtitle warnings use explicit durations and include the final cue with an unknown tape end' do
    tape = Tape.new(number: 1)
    rows = [{ timecode: '00:00:00.000', duration: 600, location: { line: 3 } }]
    assert_empty ImportPlausibilityWarnings.for_tape(tape, rows, subtitles: true)
    rows.first[:duration] = 600.001
    warning = ImportPlausibilityWarnings.for_tape(tape, rows, subtitles: true).sole
    assert_equal 'plausibility.long_subtitle', warning[:code]
    assert_equal '00:10:00.001', warning[:params][:duration]
  end

  test 'a long inferred final duration still warns when the gap is less than twenty percent' do
    tape = Tape.new(number: 1, duration: 7200)
    rows = [{ timecode: '01:48:20.000', location: { row: 2 } }]
    warning = ImportPlausibilityWarnings.for_tape(tape, rows).sole
    assert_equal 'plausibility.long_final_segment', warning[:code]
    assert_equal '00:11:40.000', warning[:params][:duration]
    assert_equal '02:00:00.000', warning[:params][:end_position]
  end

  test 'final spreadsheet warnings are combined and replacement risk is added only once' do
    tape = Tape.new(number: 1, duration: 3600)
    rows = [
      { timecode: '00:00:00.000', location: { row: 2 } },
      { timecode: '00:20:00.000', location: { row: 3 } }
    ]
    warnings = ImportPlausibilityWarnings.for_tape(tape, rows, replacement: :tape)
    assert_equal %w[plausibility.long_segment_gap plausibility.long_final_segment plausibility.replace_tape], warnings.pluck(:code)
  end

  test 'edit-table interval warnings remain separated by tape when durations are unknown' do
    interview = Struct.new(:tapes, :translation_alpha3s).new([Tape.new(number: 1), Tape.new(number: 2)], [])
    rows = [
      { tape_number: 1, timecode: '00:00:00.000' },
      { tape_number: 2, timecode: '00:00:00.000' },
      { tape_number: 1, timecode: '00:20:00.000' },
      { tape_number: 2, timecode: '00:10:00.000' }
    ]
    warnings = ImportPlausibilityWarnings.for_edit_table(interview, rows)
    assert_equal %w[plausibility.long_segment_gap plausibility.replace_interview plausibility.tape_order], warnings.pluck(:code)
    assert_equal({ row: 2, tape: 1 }, warnings.first[:location])
  end

  test 'missing translations are grouped by assigned language and ignore blank source rows' do
    Language.find_or_create_by!(code: 'ger') { |language| language.name = 'German' }
    interview = Struct.new(:tapes, :translation_alpha3s).new([], %w[eng ger])
    rows = [
      { transcript: 'Original', translation_eng: 'English', translation_ger: ' ' },
      { transcript: 'More', translation_ger: 'Deutsch' },
      { transcript: 'Last', translation_eng: ' ', translation_ger: 'Deutsch' },
      { transcript: ' ' },
      { transcript: nil }
    ].each_with_index.map { |row, i| row.merge(tape_number: 1, timecode: format('00:00:%02d.000', i)) }
    warnings = ImportPlausibilityWarnings.for_edit_table(interview, rows)
    assert_equal ['plausibility.missing_translations'] * 2, warnings.pluck(:code)
    by_language = warnings.index_by { |warning| warning[:params][:language] }
    english = by_language.fetch(Language.find_by!(code: 'eng').name)
    german = by_language.fetch(Language.find_by!(code: 'ger').name)
    assert_equal 2, english[:params][:count]
    assert_equal '3, 4', english[:params][:rows]
    assert_equal 1, german[:params][:count]
    assert_equal '2', german[:params][:rows]
    assert_empty ImportPlausibilityWarnings.for_edit_table(interview, rows, only_references: true)
    interview.translation_alpha3s = []
    assert_empty ImportPlausibilityWarnings.for_edit_table(interview, rows)
  end

  test 'missing translation summaries limit row examples while counting all omissions across tapes' do
    interview = Struct.new(:tapes, :translation_alpha3s).new([], ['eng'])
    rows = 12.times.map do |i|
      { transcript: 'Original', tape_number: i.even? ? 1 : 2, timecode: format('00:00:%02d.000', i) }
    end
    warnings = ImportPlausibilityWarnings.for_edit_table(interview, rows)
    warning = warnings.find { |issue| issue[:code] == 'plausibility.missing_translations' }
    assert_equal 12, warning[:params][:count]
    assert_equal (2..11).to_a.join(', '), warning[:params][:rows]
    assert_empty warning[:location]
    rows.each { |row| row[:translation_eng] = 'Translated' }
    assert_equal ['plausibility.tape_order'], ImportPlausibilityWarnings.for_edit_table(interview, rows).pluck(:code)
  end

  test 'tape-order warning identifies only the first decrease in both import modes' do
    interview = Struct.new(:tapes, :translation_alpha3s).new([], [])
    rows = [5, 3, 5, 2].map { |number| { tape_number: number, timecode: '00:00:01.000' } }
    [false, true].each do |only_references|
      warning = ImportPlausibilityWarnings.for_edit_table(interview, rows, only_references: only_references).sole
      assert_equal 'plausibility.tape_order', warning[:code]
      assert_equal({ row: 3, tape: 3 }, warning[:location])
      assert_equal({ previous: 5 }, warning[:params])
      assert_equal [5, 3, 5, 2], rows.pluck(:tape_number)
    end
  end

  test 'ordered tape numbers allow gaps and compare numerically' do
    interview = Struct.new(:tapes, :translation_alpha3s).new([], [])
    [[], [1], %w[1 3 3 10]].each do |numbers|
      rows = numbers.map { |number| { tape_number: number, timecode: '00:00:01.000' } }
      assert_empty ImportPlausibilityWarnings.for_edit_table(interview, rows)
    end
  end

end
