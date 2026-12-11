require 'test_helper'
require 'minitest/mock'

class AdminMailerTest < ActionMailer::TestCase
  setup do
    @umbrella = DataHelper.test_project(
      shortname: "umb#{SecureRandom.hex(2)}a",
      contact_email: 'umbrella@example.com'
    )
    InstanceSetting.current.update!(umbrella_project: @umbrella)
    @user = User.find_by!(email: 'john@example.com')
  end

  test 'registration notifications use configured umbrella sender' do
    message = AdminMailer.with(user: @user, project: @umbrella).new_registration_info.message

    assert_equal [@umbrella.contact_email], message.from
    assert_equal [@umbrella.contact_email], message.reply_to
  end

  test 'job emails omit tape context when absent or belonging to another interview' do
    interview = Project.find_by!(shortname: 'test').interviews.first
    other = Interview.create!(project: @umbrella, archive_id: "#{@umbrella.shortname}999", media_type: 'audio')
    foreign_tape = other.tapes.create!(number: 7, media_id: "#{other.archive_id}_01_01")
    [nil, foreign_tape.id].each do |tape_id|
      message = AdminMailer.with(
        receiver: @user, interview: interview, tape_id: tape_id, type: 'read_transcript_file'
      ).finished_job.message
      refute_includes message.text_part.decoded, 'Band:'
      refute_includes message.html_part.decoded, 'Band:'
    end
  end

  test 'import diagnostics use the recipient language and escape uploaded values in HTML' do
    @umbrella.update!(available_locales: %w[en de])
    @user.update!(default_locale: 'de')
    error = Timecode::ImportFormatError.new(ImportValidation.issue(
      'timecode.minutes_out_of_range', params: { value: '<script>bad</script>' }, location: { row: 2 }
    ))
    rendered = "timecode.minutes_out_of_range <script>bad</script>\nsecond issue"
    renderer = Minitest::Mock.new
    renderer.expect(:call, rendered, [error.issues, 'de'])
    ImportValidationMessages.stub(:render, renderer) do
      message = AdminMailer.with(
        receiver: @user, project: @umbrella, type: 'read_transcript', error: error
      ).finished_job.message

      assert_includes message.text_part.decoded, rendered
      assert_includes message.html_part.decoded, '&lt;script&gt;bad&lt;/script&gt;'
      assert_includes message.html_part.decoded, '<br>'
      refute_includes message.html_part.decoded, '<script>'
    end
    renderer.verify
  end
  test 'omission summaries and details use recipient locale and escape HTML' do
    @umbrella.update!(available_locales: %w[en de])
    @user.update!(default_locale: 'de')
    warning = ImportValidation.issue('registry.entries_skipped',
      params: { count: 2, ids: '<script>bad</script>, 123' }, location: { row: 4, tape: 2 })
    renderer = lambda do |issues, locale|
      assert_equal 'de', locale
      assert_equal 'registry.skipped_summary', issues.first[:code]
      assert_equal 2, issues.first[:params][:count]
      assert_equal warning, issues.last
      "Completed with omissions\n<script>bad</script>"
    end
    ImportValidationMessages.stub(:render, renderer) do
      message = AdminMailer.with(receiver: @user, project: @umbrella,
        type: 'read_edit_table', warnings: [warning]).finished_job.message
      assert_includes message.text_part.decoded, 'Completed with omissions'
      assert_includes message.text_part.decoded, '<script>bad</script>'
      assert_includes message.html_part.decoded, '&lt;script&gt;bad&lt;/script&gt;'
      refute_includes message.html_part.decoded, '<script>'
    end
  end

end
