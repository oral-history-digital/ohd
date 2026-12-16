require 'test_helper'
require 'minitest/mock'

class ReadTranscriptFileJobTest < ActiveSupport::TestCase
  setup do
    @interview = Project.find_by!(shortname: 'test').interviews.first
    @tape = @interview.tapes.first
    @user = User.find_by!(email: 'alice@example.com')
  end

  test 'spreadsheet validation matches proposed speakers without saving them or replacing segments' do
    contribution = @interview.contributions.first
    original = contribution.speaker_designation
    segment = @tape.segments.first
    original_segments = @tape.segments.pluck(:id, :timecode)
    options = {
      delete_existing: false,
      contributions_attributes: { '0' => { id: contribution.id, speaker_designation: 'PROPOSED' } }
    }
    with_spreadsheet("#{segment.timecode}\tPROPOSED\tUpdated text\n") do |path|
      writes = []
      subscriber = ->(*event) do
        sql = event.last[:sql]
        writes << sql if sql.match?(/\A\s*(INSERT|UPDATE|DELETE)\b/i)
      end
      ActiveSupport::Notifications.subscribed(subscriber, 'sql.active_record') do
        rows = TranscriptSpreadsheetImport.new(@tape, 'eng', options).validate!(path)
        assert_equal contribution.person_id, rows.first[:speaker_id]
        assert_equal segment.id, rows.first[:segment].id
      end
      assert_empty writes
    end
    assert_equal original, contribution.reload.speaker_designation
    assert_equal original_segments, @tape.segments.pluck(:id, :timecode)
  end

  test 'spreadsheet and subtitle imports map upload labels without changing saved designations' do
    contribution = @interview.contributions.first
    contribution.update!(speaker_designation: 'FT')
    @tape.duration = 60
    @tape.save!
    uploads = {
      '.csv' => "TIMECODE\tSPEAKER\tTRANSCRIPT\n00:00:01.000\tspeaker_00\tText\n",
      '.vtt' => "WEBVTT\n\n00:00:01.000 --> 00:00:02.000\n<v speaker_00> Text\n"
    }
    uploads.each do |extension, content|
      with_upload(content, extension) do |path|
        ReadTranscriptFileJob.new.perform(
          interview: @interview, tape_id: @tape.id, locale: 'eng', file_path: path, delete_existing: true,
          contributions_attributes: { '0' => { id: contribution.id, speaker_designation: 'speaker_00' } }
        )
      end
      assert_equal contribution.person_id, @tape.segments.reload.sole.speaker_id
      assert_equal 'FT', contribution.reload.speaker_designation
      assert_equal 'FT', @interview.contributions.find(contribution.id).speaker_designation
    end
  end

  test 'speaker-only spreadsheet import preserves the saved designation and text' do
    contribution = @interview.contributions.first
    contribution.update!(speaker_designation: 'FT')
    segment = @tape.segments.first
    original_text = segment.text('eng')
    with_spreadsheet("#{segment.timecode}\tspeaker_00\tReplacement text\n") do |path|
      ReadTranscriptFileJob.new.perform(
        interview: @interview, tape_id: @tape.id, locale: 'eng', file_path: path, update_only_speakers: true,
        contributions_attributes: { '0' => { id: contribution.id, speaker_designation: 'speaker_00' } }
      )
    end
    assert_equal contribution.person_id, segment.reload.speaker_id
    assert_equal original_text, segment.text('eng')
    assert_equal 'FT', contribution.reload.speaker_designation
  end

  test 'ODT import uses temporary labels to split speakers without changing saved designations' do
    first, second = @interview.contributions.order(:id).to_a
    first.update!(speaker_designation: 'FT')
    second.update!(speaker_designation: 'OTHER')
    Yomu.stub(:read, 'speaker_00 First turn speaker_01 Second turn') do
      with_upload('ODT contents are read by Yomu', '.odt') do |path|
        ReadTranscriptFileJob.new.perform(
          interview: @interview, tape_id: @tape.id, locale: 'eng', file_path: path, delete_existing: true,
          tape_durations: '00:01:00', time_shifts: '00:00:00',
          contributions_attributes: {
            '0' => { id: first.id, speaker_designation: 'speaker_00' },
            '1' => { id: second.id, speaker_designation: 'speaker_01' }
          }
        )
      end
    end
    segments = @tape.segments.reload.order(:timecode)
    assert_equal [first.person_id, second.person_id], segments.pluck(:speaker_id)
    assert_equal ['First turn', 'Second turn'], segments.map { |segment| segment.text('eng').strip }
    assert_equal 'FT', first.reload.speaker_designation
    assert_equal 'OTHER', second.reload.speaker_designation
  end

  test 'imports comma and semicolon CSV using the same delimiter as speaker discovery' do
    @tape.duration = 60
    @tape.save!
    [';', ','].each do |delimiter|
      text = "Text, with; punctuation and \"quotes\""
      content = CSV.generate(**CSV_OPTIONS.merge(col_sep: delimiter)) do |csv|
        csv << %w[Timecode Speaker Transcript]
        csv << ['00:00:01.000', 'INT', text]
      end
      with_upload(content, '.csv') do |path|
        assert_equal ['INT'], ImportSpeakerLabels.new({ interview: @interview, file_path: path }).call
        ReadTranscriptFileJob.new.perform(
          interview: @interview, tape_id: @tape.id, locale: 'eng', file_path: path, delete_existing: true
        )
      end
      assert_equal text, @tape.segments.sole.text('eng')
    end
  end

  test 'successful import email includes the destination tape number in both formats' do
    @tape.duration = 60
    @tape.save!
    with_spreadsheet("00:00:01.000\t\tText\n") do |path|
      assert_difference 'ActionMailer::Base.deliveries.count', 1 do
        ReadTranscriptFileJob.perform_now(
          interview: @interview, tape_id: @tape.id, locale: 'eng', file_path: path,
          filename: 'transcript.csv', user: @user, delete_existing: true
        )
      end
    end
    message = ActionMailer::Base.deliveries.last
    assert_includes message.text_part.decoded, "Band: #{@tape.number}"
    assert_includes message.html_part.decoded, "Band: #{@tape.number}"
  end

  test 'final spreadsheet duration accepts the exact limit and rejects an extra millisecond' do
    @tape.duration = 100_000
    @tape.save!
    with_spreadsheet("00:00:00.001\t\tText\n") do |path|
      ReadTranscriptFileJob.new.perform(
        interview: @interview, tape_id: @tape.id, locale: 'eng', file_path: path, delete_existing: true
      )
      assert_equal 99_999.999, @tape.segments.sole.reload.duration.to_f
    end
    with_spreadsheet("00:00:00.000\t\tText\n") do |path|
      error = assert_raises(Timecode::ImportFormatError) do
        TranscriptSpreadsheetImport.new(@tape, 'eng', delete_existing: true).validate!(path)
      end
      assert_equal 'duration.final_segment_too_long', error.issues.sole[:code]
    end
  end

  test 'unknown tape duration does not trigger the final duration limit' do
    @tape.duration = nil
    @tape.save!
    with_spreadsheet("00:05:00.000\t\tText\n") do |path|
      rows = TranscriptSpreadsheetImport.new(@tape, 'eng', delete_existing: true).validate!(path)
      assert_equal 1, rows.size
    end
  end

  test 'emails an oversized final duration once and preserves existing segments during replacement' do
    @tape.duration = 104_400
    @tape.save!
    original = @tape.segments.pluck(:id, :timecode)
    reported = []
    render_codes = lambda do |issues, _locale|
      reported.replace(issues)
      issues.map { |issue| issue[:code] }.join("\n")
    end
    ImportValidationMessages.stub(:render, render_codes) do
      with_spreadsheet("00:05:00.000\t\tText\n") do |path|
        assert_difference 'ActionMailer::Base.deliveries.count', 1 do
          ReadTranscriptFileJob.perform_now(
            interview: @interview, tape_id: @tape.id, locale: 'eng', file_path: path,
            filename: 'transcript.csv', user: @user, delete_existing: true
          )
        end
      end
    end
    assert_equal original, @tape.segments.pluck(:id, :timecode)
    assert_equal ['duration.final_segment_too_long'], reported.pluck(:code)
    body = ActionMailer::Base.deliveries.last.text_part.decoded
    assert_includes body, 'duration.final_segment_too_long'
    assert_includes body, "Band: #{@tape.number}"
    assert_includes ActionMailer::Base.deliveries.last.html_part.decoded, "Band: #{@tape.number}"
    refute_includes body, 'Mysql2::Error'
    refute_includes body, 'transcript_spreadsheet_import.rb'
  end

  test 'oversized subtitle cues reject replacement before deleting existing segments' do
    original = @tape.segments.pluck(:id, :timecode)
    content = "WEBVTT\n\n00:00:00.000 --> 28:00:00.000\nFirst\n\n30:00:00.000 --> 58:00:00.000\nSecond\n"
    with_upload(content, '.vtt') do |path|
      error = assert_raises(Timecode::ImportFormatError) do
        ReadTranscriptFileJob.new.perform(
          interview: @interview, tape_id: @tape.id, locale: 'eng', file_path: path, delete_existing: true
        )
      end
      assert_equal ['duration.segment_too_long'] * 2, error.issues.pluck(:code)
    end
    assert_equal original, @tape.segments.pluck(:id, :timecode)
  end

  test 'emails all oversized non-final spreadsheet durations once without replacing segments' do
    @tape.duration = nil
    @tape.save!
    original = @tape.segments.pluck(:id, :timecode)
    reported = []
    renderer = lambda do |issues, _locale|
      reported.replace(issues)
      issues.map { |issue| issue[:code] }.join("\n")
    end
    ImportValidationMessages.stub(:render, renderer) do
      with_spreadsheet("00:00:00.000\t\tFirst\n28:00:00.000\t\tSecond\n56:00:00.000\t\tLast\n") do |path|
        assert_difference 'ActionMailer::Base.deliveries.count', 1 do
          ReadTranscriptFileJob.perform_now(
            interview: @interview, tape_id: @tape.id, locale: 'eng', file_path: path,
            filename: 'transcript.csv', user: @user, delete_existing: true
          )
        end
      end
    end
    assert_equal ['duration.segment_too_long'] * 2, reported.pluck(:code)
    assert_equal [2, 3], reported.map { |issue| issue[:location][:row] }
    assert_equal original, @tape.segments.pluck(:id, :timecode)
    assert_includes ActionMailer::Base.deliveries.last.text_part.decoded, 'duration.segment_too_long'
  end

  test 'tape-boundary errors preserve existing segments during replacement' do
    @tape.duration = 600
    @tape.save!
    original = @tape.segments.pluck(:id, :timecode)
    cases = [
      ['.csv', "Timecode\tSpeaker\tTranskript\n00:10:01.001\t\tText\n", 'timecode.after_tape_end'],
      ['.vtt', "WEBVTT\n\n00:09:59.000 --> 00:10:01.001\nText\n", 'duration.end_after_tape_end']
    ]
    cases.each do |extension, content, code|
      with_upload(content, extension) do |path|
        error = assert_raises(Timecode::ImportFormatError) do
          ReadTranscriptFileJob.new.perform(
            interview: @interview, tape_id: @tape.id, locale: 'eng', file_path: path, delete_existing: true
          )
        end
        assert_equal [code], error.issues.pluck(:code)
      end
      assert_equal original, @tape.segments.pluck(:id, :timecode)
    end
  end

  test 'emails ODT timing errors once and preserves the transcript' do
    reported = []
    render_codes = lambda do |issues, _locale|
      reported.replace(issues)
      issues.map { |issue| issue[:code] }.join("\n")
    end
    ImportValidationMessages.stub(:render, render_codes) do
      original = @tape.segments.pluck(:id)
      assert_difference 'ActionMailer::Base.deliveries.count', 1 do
        with_upload('unused', '.odt') do |path|
          ReadTranscriptFileJob.perform_now(
            interview: @interview, tape_id: @tape.id, locale: 'eng', file_path: path,
            filename: 'transcript.odt', user: @user, delete_existing: true,
            tape_durations: '00:61:00', time_shifts: '00:00:60'
          )
        end
      end
      assert_equal original, @tape.segments.pluck(:id)
      body = ActionMailer::Base.deliveries.last.text_part.decoded
      assert_equal %w[odt.timing_format odt.timing_format], reported.map { |issue| issue[:code] }
      assert_equal %w[duration time_shift], reported.map { |issue| issue[:location][:field] }
      assert_equal %w[00:61:00 00:00:60], reported.map { |issue| issue[:params][:value] }
      assert_includes body, 'odt.timing_format'
    end
  end

  test 'replaces a transcript with canonical timecodes converted from frames' do
    with_spreadsheet(" 00:00:01:24 \t\tFirst\n00:00:03:00\t\tSecond\n") do |path|
      ReadTranscriptFileJob.new.perform(
        interview: @interview, tape_id: @tape.id, locale: 'eng', file_path: path,
        frame_rate: '25', delete_existing: 'true'
      )
    end

    assert_equal %w[00:00:01.960 00:00:03.000], @tape.segments.order(:timecode).pluck(:timecode)
    assert_equal 'First', @tape.segments.find_by!(timecode: '00:00:01.960').text('eng')
  end

  test 'trims surrounding whitespace in spreadsheet timestamps without an option' do
    with_spreadsheet(" 00:00:01.000 \t\tText\n") do |path|
      ReadTranscriptFileJob.new.perform(
        interview: @interview, tape_id: @tape.id, locale: 'eng', file_path: path, delete_existing: true
      )
    end
    assert_equal ['00:00:01.000'], @tape.segments.pluck(:timecode)
  end

  test 'emails all invalid timecodes once and preserves the old transcript' do
    reported = []
    render_codes = lambda do |issues, _locale|
      reported.replace(issues)
      issues.map { |issue| issue[:code] }.join("\n")
    end
    ImportValidationMessages.stub(:render, render_codes) do
      original = @tape.segments.pluck(:id, :timecode)
      rows = "00:00:01.000\t\tFirst\n00:01:54.00\t\tSecond\n" \
             "00:61:49.000\t\tThird\n00:02:60.000\t\tFourth\n00:04:29:000\t\tFifth\n"
      assert_difference 'ActionMailer::Base.deliveries.count', 1 do
        with_spreadsheet(rows) do |path|
          ReadTranscriptFileJob.perform_now(
            interview: @interview, tape_id: @tape.id, locale: 'eng', file_path: path,
            filename: 'transcript.csv', user: @user, delete_existing: true
          )
        end
      end

      assert_equal original, @tape.segments.pluck(:id, :timecode)
      email = ActionMailer::Base.deliveries.last
      assert_equal [@user.email], email.to
      assert_includes email.text_part.decoded, 'transcript.csv'
      assert_equal %w[timecode.milliseconds_format timecode.minutes_out_of_range timecode.seconds_out_of_range timecode.milliseconds_format],
                   reported.map { |issue| issue[:code] }
      assert_equal [3, 4, 5, 6], reported.map { |issue| issue[:location][:row] }
      reported.each { |issue| refute issue[:location].key?(:sheet) }
      assert_equal %w[00:01:54.00 00:61:49.000 00:02:60.000 00:04:29:000], reported.map { |issue| issue[:params][:value] }
      reported.each { |issue| assert_includes email.text_part.decoded, issue[:code] }
      assert_includes email.html_part.decoded, '<br>'
      refute_includes email.text_part.decoded, 'transcript_spreadsheet_import.rb'
    end
  end

  test 'keeps worksheet names for spreadsheet row locations' do
    rows = TranscriptSpreadsheetImport.new(@tape, 'eng', delete_existing: true).validate!(
      Rails.root.join('test/files/transcript_de.ods').to_s
    )

    assert rows.any?
    rows.each do |row|
      assert row[:location][:sheet].present?
      assert row[:location][:row].positive?
    end
  end

  test 'rejects repeated upload timestamps regardless of speaker even during replacement' do
    first_speaker, second_speaker = @interview.contributions.order(:id).to_a
    first_speaker.update!(speaker_designation: 'IP_MH')
    second_speaker.update!(speaker_designation: 'INT_NM')
    original = @tape.segments.pluck(:id, :timecode, :speaker_id)

    [false, true].each do |replace|
      [%w[IP_MH INT_NM], ['', '']].each do |labels|
        with_spreadsheet("00:00:01.000\t#{labels[0]}\tFirst\n 00:00:01.000 \t#{labels[1]}\tSecond\n") do |path|
          error = assert_raises(Timecode::ImportFormatError) do
            ReadTranscriptFileJob.new.perform(
              interview: @interview, tape_id: @tape.id, locale: 'eng', file_path: path,
              delete_existing: replace
            )
          end
          assert_equal [2, 3], error.issues.map { |issue| issue[:location][:row] }
          assert_equal %w[segment.ambiguous segment.ambiguous], error.issues.pluck(:code)
          assert_equal [2, 2], error.issues.map { |issue| issue[:params][:count] }
        end
        assert_equal original, @tape.segments.pluck(:id, :timecode, :speaker_id)
      end
    end
  end

  test 'rejects stored duplicate timestamps regardless of speaker' do
    first_speaker, second_speaker = @interview.contributions.order(:id).to_a
    first_speaker.update!(speaker_designation: 'IP_MH')
    pairs = [
      [first_speaker.person_id, first_speaker.person_id],
      [first_speaker.person_id, second_speaker.person_id],
      [nil, nil],
      [nil, first_speaker.person_id]
    ]
    pairs.each_with_index do |speakers, index|
      timecode = format('00:31:%02d.000', index)
      speakers.each { |speaker_id| @tape.segments.create!(interview: @interview, timecode: timecode, speaker_id: speaker_id) }
      ['', 'IP_MH'].each do |label|
        with_spreadsheet("#{timecode}\t#{label}\tText\n") do |path|
          error = assert_raises(Timecode::ImportFormatError) do
            ReadTranscriptFileJob.new.perform(interview: @interview, tape_id: @tape.id, locale: 'eng', file_path: path)
          end
          assert_equal 'segment.duplicate_existing', error.issues.sole[:code]
          assert_equal({ value: timecode, count: 2, timecode: timecode }, error.issues.sole[:params])
        end
      end
    end
  end

  test 'replacement accepts unique file timestamps despite stored duplicates' do
    2.times { @tape.segments.create!(interview: @interview, timecode: '00:31:15.000') }
    with_spreadsheet("00:31:15.000\t\tFirst\n00:31:15.001\t\tSecond\n") do |path|
      ReadTranscriptFileJob.new.perform(
        interview: @interview, tape_id: @tape.id, locale: 'eng', file_path: path, delete_existing: true
      )
    end
    assert_equal %w[00:31:15.000 00:31:15.001], @tape.segments.order(:timecode).pluck(:timecode)
  end

  test 'matching ignores identical timestamps on a different tape' do
    timecode = '00:31:15.000'
    target = @tape.segments.create!(interview: @interview, timecode: timecode)
    other = @interview.tapes.create!(number: @interview.tapes.maximum(:number).to_i + 1,
                                   media_id: "#{@interview.archive_id}_99_99")
    other.segments.create!(interview: @interview, timecode: timecode)
    with_spreadsheet("#{timecode}\t\tUpdated\n") do |path|
      ReadTranscriptFileJob.new.perform(interview: @interview, tape_id: @tape.id, locale: 'eng', file_path: path)
    end
    assert_equal 'Updated', target.reload.text('eng')
  end

  test 'rejects duplicate subtitle timestamps during replacement' do
    {
      '.vtt' => "WEBVTT\n\n00:00:01.000 --> 00:00:02.000\n<v FIRST> Text\n\n00:00:01.000 --> 00:00:03.000\n<v SECOND> Text\n",
      '.srt' => "1\n00:00:01,000 --> 00:00:02,000\nText\n\n2\n00:00:01,000 --> 00:00:03,000\nText\n"
    }.each do |extension, content|
      with_upload(content, extension) do |path|
        error = assert_raises(Timecode::ImportFormatError) do
          ReadTranscriptFileJob.new.perform(
            interview: @interview, tape_id: @tape.id, locale: 'eng', file_path: path, delete_existing: true
          )
        end
        assert_equal %w[segment.ambiguous segment.ambiguous], error.issues.pluck(:code)
      end
    end
  end

  test 'counts all stored segments at the timestamp instead of separate speaker groups' do
    first_speaker, second_speaker = @interview.contributions.order(:id).to_a
    [first_speaker.person_id, first_speaker.person_id, second_speaker.person_id, nil].each do |speaker_id|
      @tape.segments.create!(interview: @interview, timecode: '00:31:15.000', speaker_id: speaker_id)
    end
    with_spreadsheet("00:31:15.000\t\tText\n") do |path|
      error = assert_raises(Timecode::ImportFormatError) do
        TranscriptSpreadsheetImport.new(@tape, 'eng', {}).validate!(path)
      end
      assert_equal 'segment.duplicate_existing', error.issues.sole[:code]
      assert_equal 4, error.issues.sole[:params][:count]
    end
  end

  test 'rejects timecodes that go backwards' do
    with_spreadsheet("100:00:00.000\t\tFirst\n99:59:59.999\t\tSecond\n") do |path|
      error = assert_raises(Timecode::ImportFormatError) do
        ReadTranscriptFileJob.new.perform(
          interview: @interview, tape_id: @tape.id, locale: 'eng', file_path: path
        )
      end
      assert_equal 'timecode.out_of_order', error.issues.first[:code]
      assert_equal '100:00:00.000', error.issues.first[:params][:previous]
    end
  end

  test 'rejects a tape belonging to another project before replacing segments' do
    project = Project.find_by!(shortname: 'ohd')
    other = Interview.create!(project: project, archive_id: 'ohd999', media_type: 'audio')
    other_tape = Tape.create!(interview: other, number: 1, media_id: 'ohd999_01_01')
    existing = other_tape.segments.create!(interview: other, timecode: '00:00:00.000')

    with_spreadsheet("00:00:01.000\t\tFirst\n") do |path|
      assert_raises(ActiveRecord::RecordNotFound) do
        ReadTranscriptFileJob.new.perform(
          interview: @interview, tape_id: other_tape.id, locale: 'eng', file_path: path, delete_existing: true
        )
      end
    end

    assert_equal [existing.id], other_tape.segments.pluck(:id)
  end

  test 'imports VTT cues with short timestamps and keeps their explicit duration' do
    content = <<~VTT
      WEBVTT

      NOTE This is metadata

      cue-1
      00:01.500 --> 00:03.750 align:start
      First line
      Second line
    VTT
    with_upload(content, '.vtt') do |path|
      ReadTranscriptFileJob.new.perform(
        interview: @interview, tape_id: @tape.id, locale: 'eng', file_path: path, delete_existing: true
      )
    end

    segment = @tape.segments.sole
    assert_equal '00:00:01.500', segment.timecode
    assert_equal 2.25, segment.duration
    assert_includes segment.text('eng'), 'Second line'
  end

  test 'subtitle imports retain millisecond durations when saved and exported' do
    with_upload("WEBVTT\n\n00:00:01.000 --> 00:00:02.234\nText\n", '.vtt') do |path|
      ReadTranscriptFileJob.new.perform(
        interview: @interview, tape_id: @tape.id, locale: 'eng', file_path: path, delete_existing: true
      )
    end
    segment = @tape.segments.sole.reload
    assert_equal BigDecimal('1.234'), segment.duration
    assert_includes segment.as_vtt_subtitles('eng'), '00:00:01.000 --> 00:00:02.234'
  end

  test 'imports SRT commas and hours above 99 without converting timestamps inside the text' do
    content = "1\r\n100:00:01,000 --> 100:00:02,250\r\nMention 00:00:15,250 in the cue.\r\n"
    with_upload(content, '.srt') do |path|
      ReadTranscriptFileJob.new.perform(
        interview: @interview, tape_id: @tape.id, locale: 'eng', file_path: path, delete_existing: true
      )
    end

    segment = @tape.segments.sole
    assert_equal '100:00:01.000', segment.timecode
    assert_equal 1.25, segment.duration
    assert_equal 'Mention 00:00:15,250 in the cue.', segment.text('eng')
  end

  test 'emails invalid VTT boundaries and preserves existing segments during replacement' do
    reported = []
    render_codes = lambda do |issues, _locale|
      reported.replace(issues)
      issues.map { |issue| issue[:code] }.join("\n")
    end
    ImportValidationMessages.stub(:render, render_codes) do
      content = <<~VTT
        WEBVTT

        00:61:49.000 --> 00:01:54.00
        Bad start and end

        00:00:05.000 --> 00:00:04.000
        Reversed cue
      VTT
      original = @tape.segments.pluck(:id, :timecode)
      assert_difference 'ActionMailer::Base.deliveries.count', 1 do
        with_upload(content, '.vtt') do |path|
          ReadTranscriptFileJob.perform_now(
            interview: @interview, tape_id: @tape.id, locale: 'eng', file_path: path,
            filename: 'transcript.vtt', user: @user, delete_existing: true
          )
        end
      end

      assert_equal original, @tape.segments.pluck(:id, :timecode)
      body = ActionMailer::Base.deliveries.last.text_part.decoded
      assert_equal %w[timecode.minutes_out_of_range subtitle.vtt_format subtitle.interval], reported.map { |issue| issue[:code] }
      assert_equal [3, 3, 6], reported.map { |issue| issue[:location][:line] }
      assert_equal %w[start end], reported.first(2).map { |issue| issue[:location][:field] }
      assert_equal({ start: '00:00:05.000', end: '00:00:04.000' }, reported.last[:params])
      reported.each { |issue| assert_includes body, issue[:code] }
      refute_includes body, 'transcript_subtitle_reader.rb'
    end
  end

  test 'reports the comma requirement for a malformed SRT timestamp' do
    with_upload("1\n00:00:01.000 --> 00:00:02,000\nText\n", '.srt') do |path|
      error = assert_raises(Timecode::ImportFormatError) do
        ReadTranscriptFileJob.new.perform(
          interview: @interview, tape_id: @tape.id, locale: 'eng', file_path: path
        )
      end
      assert_equal 'subtitle.srt_format', error.issues.first[:code]
      assert_equal({ line: 2, field: 'start' }, error.issues.first[:location])
      assert_equal '00:00:01.000', error.issues.first[:params][:value]
    end
  end

  private

  # Writes tab-delimited transcript rows to a temporary upload.
  #
  # @param rows [String] Source rows below the header
  # @yieldparam path [String] Temporary spreadsheet path
  # @return [void]
  def with_spreadsheet(rows)
    with_upload("TIMECODE\tSPEAKER\tTRANSCRIPT\n#{rows}", '.csv') { |path| yield path }
  end

  # Writes a temporary upload for the job to read.
  #
  # @param content [String] File contents
  # @param extension [String] Extension indicating the import format
  # @yieldparam path [String] Temporary upload path
  # @return [void]
  def with_upload(content, extension)
    Tempfile.create(['transcript', extension]) do |file|
      file.write(content)
      file.flush
      yield file.path
    end
  end
end
