require 'test_helper'
require 'minitest/mock'

class EditTablesControllerTest < ActionController::TestCase
  include Devise::Test::ControllerHelpers

  test 'queues the original filename and defers contribution updates' do
    project = Project.find_by!(shortname: 'test')
    interview = project.interviews.first
    contribution = interview.contributions.first
    original = contribution.speaker_designation
    sign_in User.find_by!(email: 'alice@example.com')
    queued = nil
    @controller.stub(:current_project, project) do
      ReadEditTableJob.stub(:perform_later, ->(options) { queued = options }) do
        post :create, params: {
          format: :json, locale: 'en',
          edit_table: {
            archive_id: interview.archive_id,
            data: fixture_file_upload(Rails.root.join('test/files/transcript_de.csv'), 'text/csv'),
            skip_invalid_register_links: 'true',
            contributions_attributes: { '0' => { id: contribution.id, speaker_designation: 'CHANGED' } }
          }
        }
      end
    end
    assert_response :ok
    assert_equal original, contribution.reload.speaker_designation
    assert_equal 'transcript_de.csv', queued.fetch(:filename)
    assert_equal 'true', queued.fetch(:skip_invalid_register_links)
  ensure
    FileUtils.rm_f(queued[:file_path]) if queued
  end

  test 'rejects an interview from another project before queuing' do
    project = Project.find_by!(shortname: 'test')
    other = Project.find_by!(shortname: 'ohd')
    sign_in User.find_by!(email: 'alice@example.com')
    @controller.stub(:current_project, other) do
      assert_raises(ActiveRecord::RecordNotFound) do
        post :create, params: {
          format: :json, locale: 'en', edit_table: { archive_id: project.interviews.first.archive_id }
        }
      end
    end
  end
  test 'pre-check validates rows without writes and cleans up its copy' do
    with_validation_table('00:00:01.000') do |parameters, project|
      assert_read_only_validation(parameters, project)
    end
    assert_response :ok
    assert_equal({ 'valid' => true, 'issues' => [], 'warnings' => [] }, JSON.parse(response.body))
  end

  test 'full edit-table checks warn about partial tapes but references-only checks do not' do
    with_validation_table('00:05:00.000') do |parameters, project|
      interview = project.interviews.first
      tape = interview.tapes.find_by!(number: 1)
      tape.duration = 3600
      tape.save!
      tape.segments.create!(interview: interview, timecode: '00:05:00.000')
      assert_read_only_validation(parameters, project)
      assert_response :ok
      result = JSON.parse(response.body)
      assert_equal true, result['valid']
      assert_empty result['issues']
      assert_equal %w[plausibility.long_final_segment plausibility.replace_interview], result['warnings'].pluck('code')
      assert_equal({ 'row' => 2, 'tape' => 1 }, result['warnings'].first['location'])
      parameters[:edit_table][:only_references] = 'true'
      assert_read_only_validation(parameters, project)
      assert_response :ok
      assert_empty JSON.parse(response.body)['warnings']
    end
  end

  test 'pre-check returns timestamp issues with row locations' do
    with_validation_table('00:61:00.000') do |parameters, project|
      assert_read_only_validation(parameters, project)
    end
    assert_response :unprocessable_entity
    result = JSON.parse(response.body)
    assert_equal false, result['valid']
    assert_equal 'timecode.minutes_out_of_range', result['issues'].first['code']
    assert_equal 2, result['issues'].first['location']['row']
    assert_equal '00:61:00.000', result['issues'].first['params']['value']
  end

  test 'pre-check warns about missing assigned translations without blocking or writing' do
    interview = Project.find_by!(shortname: 'test').interviews.first
    interview.interview_languages.where("spec like '%_translation'").destroy_all
    language = Language.find_or_create_by!(code: 'ger') { |record| record.name = 'German' }
    interview.interview_languages.create!(language: language, spec: 'primary_translation')
    with_validation_table('00:00:01.000', transcript: 'Original text') do |parameters, project|
      tape = interview.tapes.find_by!(number: 1)
      tape.segments.find_or_create_by!(interview: interview, timecode: '00:00:01.000')
      assert_read_only_validation(parameters, project)
      assert_response :ok
      result = JSON.parse(response.body)
      assert_equal true, result['valid']
      assert_empty result['issues']
      warning = result['warnings'].sole
      assert_equal 'plausibility.missing_translations', warning['code']
      assert_equal 1, warning['params']['count']
      assert_equal '2', warning['params']['rows']
      assert_equal language.name, warning['params']['language']
      parameters[:edit_table][:only_references] = 'true'
      assert_read_only_validation(parameters, project)
      assert_response :ok
      assert_empty JSON.parse(response.body)['warnings']
    end
  end

  test 'pre-check warns about interleaved tapes without rejecting valid timestamps' do
    with_validation_table(['00:00:01.000', '00:00:01.000', '00:00:02.000'], tape_numbers: [5, 3, 5]) do |parameters, project|
      assert_read_only_validation(parameters, project)
    end
    assert_response :ok
    result = JSON.parse(response.body)
    assert_equal true, result['valid']
    assert_empty result['issues']
    warning = result['warnings'].sole
    assert_equal 'plausibility.tape_order', warning['code']
    assert_equal({ 'row' => 3, 'tape' => 3 }, warning['location'])
    assert_equal 5, warning['params']['previous']
  end

  test 'decreasing timestamps within a tape still block the pre-check' do
    with_validation_table(['00:00:02.000', '00:00:01.000'], tape_numbers: [5, 5]) do |parameters, project|
      assert_read_only_validation(parameters, project)
    end
    assert_response :unprocessable_entity
    result = JSON.parse(response.body)
    assert_equal false, result['valid']
    assert_equal 'timecode.out_of_order', result['issues'].sole['code']
  end

  test 'pre-check warns when a translation column targets an unassigned language' do
    with_validation_table('00:00:01.000', translation_columns: ['ger']) do |parameters, project|
      assert_read_only_validation(parameters, project)
    end
    assert_response :ok
    result = JSON.parse(response.body)
    assert_equal true, result['valid']
    assert_empty result['issues']
    warning = result['warnings'].sole
    assert_equal 'translation.unassigned_language', warning['code']
    assert_equal 'ger', warning['params']['language']
    assert_includes warning['params']['column'], '(ger)'
  end

  test 'pre-check reports invalid register links without writes' do
    with_validation_table('00:00:01.000', registry_references: 'missing') do |parameters, project|
      assert_read_only_validation(parameters, project)
    end
    assert_response :unprocessable_entity
    issue = JSON.parse(response.body)['issues'].sole
    assert_equal 'registry.entries_not_found', issue['code']
    assert_equal 2, issue['location']['row']
    assert_equal 'registry_references', issue['location']['field']
    assert_includes issue['params']['ids'], 'missing'
  end

  test 'skip option returns register omissions as warnings and can be disabled again' do
    with_validation_table('00:00:01.000', registry_references: 'missing') do |parameters, project|
      parameters[:edit_table][:skip_invalid_register_links] = 'true'
      assert_read_only_validation(parameters, project)
      assert_response :ok
      result = JSON.parse(response.body)
      assert_equal true, result['valid']
      assert_empty result['issues']
      warning = result['warnings'].sole
      assert_equal 'registry.entries_skipped', warning['code']
      assert_equal 1, warning['params']['count']
      assert_equal 'missing', warning['params']['ids']
      parameters[:edit_table][:skip_invalid_register_links] = 'false'
      assert_read_only_validation(parameters, project)
      assert_response :unprocessable_entity
    end
  end

  test 'speaker discovery uses the edit table headers without validating timestamps or writing' do
    with_validation_table('invalid') do |parameters, project|
      assert_read_only_validation(parameters, project, action: :speakers)
    end
    assert_response :ok
    assert_equal({ 'speakers' => ['INT'] }, JSON.parse(response.body))
  end

  test 'speaker discovery enforces authorization and project membership' do
    with_validation_table('invalid') do |parameters, project|
      sign_in User.find_by!(email: 'john@example.com')
      assert_read_only_validation(parameters, project, action: :speakers)
      assert_response :forbidden

      sign_in User.find_by!(email: 'alice@example.com')
      @controller.stub(:current_project, Project.find_by!(shortname: 'ohd')) do
        assert_raises(ActiveRecord::RecordNotFound) { post :speakers, params: parameters }
      end
    end
  end

  test 'references-only pre-check checks existing segment targets' do
    with_validation_table('99:00:00.000') do |parameters, project|
      parameters[:edit_table][:only_references] = 'true'
      assert_read_only_validation(parameters, project)
    end
    assert_response :unprocessable_entity
    assert_equal 'segment.not_unique', JSON.parse(response.body)['issues'].first['code']
  end

  test 'pre-check rejects unauthorized and cross-project requests' do
    with_validation_table('00:00:01.000') do |parameters, project|
      sign_in User.find_by!(email: 'john@example.com')
      assert_read_only_validation(parameters, project)
      assert_response :forbidden
      sign_in User.find_by!(email: 'alice@example.com')
      @controller.stub(:current_project, Project.find_by!(shortname: 'ohd')) do
        assert_raises(ActiveRecord::RecordNotFound) { post :validate, params: parameters }
      end
    end
  end

  test 'pre-check requires authentication and identifies transcript files' do
    with_validation_table('00:00:01.000') do |parameters, project|
      sign_out User.find_by!(email: 'alice@example.com')
      assert_read_only_validation(parameters, project)
      assert_response :unauthorized
    end
    with_validation_table('00:00:01.000') do |parameters, project|
      parameters[:edit_table][:data] = fixture_file_upload(Rails.root.join('test/files/transcript_de.csv'), 'text/csv')
      assert_read_only_validation(parameters, project)
      assert_response :unprocessable_entity
      issues = JSON.parse(response.body).fetch('issues')
      assert_equal ['file.transcript_in_edit_table'], issues.pluck('code')
    end
  end

  test 'pre-check rejects foreign contributions and cleans up after exceptions' do
    with_validation_table('00:00:01.000') do |parameters, project|
      interview = project.interviews.first
      other = Interview.create!(project: project, archive_id: "#{project.shortname}999", media_type: 'audio')
      source = interview.contributions.first
      contribution = other.contributions.create!(person: source.person, contribution_type: source.contribution_type)
      parameters[:edit_table][:contributions_attributes] = {
        '0' => { id: contribution.id, speaker_designation: 'FOREIGN' }
      }
      files = Dir.glob(Rails.root.join('tmp/edit-table-*'))
      @controller.stub(:current_project, project) do
        assert_raises(ActiveRecord::RecordNotFound) { post :validate, params: parameters }
      end
      assert_equal files, Dir.glob(Rails.root.join('tmp/edit-table-*'))
    end
  end

  test 'transcript uploads return a wrong-file issue during discovery and pre-check without writes' do
    with_validation_table('00:00:01.000') do |parameters, project|
      Tempfile.create(['wrong-import', '.csv']) do |file|
        file.write("Timecode;Speaker;Transcript\n00:00:01.000;INT;Text\n")
        file.flush
        parameters[:edit_table][:data] = Rack::Test::UploadedFile.new(file.path, 'text/csv')
        [:speakers, :validate].each do |action|
          assert_read_only_validation(parameters, project, action: action)
          assert_response :unprocessable_entity
          assert_equal ['file.transcript_in_edit_table'], JSON.parse(response.body)['issues'].pluck('code')
        end
      end
    end
  end

  private

  # Builds a CSV from the interview's actual export headers.
  # @param timecode [String, Array<String>] Timecodes to validate
  # @param tape_numbers [Array<Integer>, nil] Tape number for each row
  # @param translation_columns [Array<String>] Extra source translation columns by language code
  # @param transcript [String, nil] Original transcript text
  # @param registry_references [String, nil] Register IDs to check
  # @yieldparam parameters [Hash] Upload request
  # @yieldparam project [Project] Destination project
  # @return [void]
  def with_validation_table(timecode, registry_references: nil, transcript: nil, tape_numbers: nil, translation_columns: [])
    project = Project.find_by!(shortname: 'test')
    interview = project.interviews.first
    sign_in User.find_by!(email: 'alice@example.com')
    Tempfile.create(['edit-precheck-test', '.csv']) do |file|
      header = CSV.parse(EditTableImportTemplate.new(interview, :en).csv, **CSV_OPTIONS).first
      csv = CSV.new(file, **CSV_OPTIONS)
      translation_columns.each do |code|
        header << "#{TranslationValue.for('edit_column_header.translation', :en)} (#{code})"
      end
      csv << header
      Array(timecode).each_with_index do |timestamp, index|
        values = [tape_numbers ? tape_numbers[index] : 1, timestamp, 'INT', transcript]
        values[interview.edit_table_header_columns.index('registry_references')] = registry_references if registry_references
        translation_columns.each do |code|
          heading = "#{TranslationValue.for('edit_column_header.translation', :en)} (#{code})"
          values[header.index(heading)] = 'Translation text'
        end
        csv << values
      end
      csv.flush
      yield({
        format: :json, locale: 'en', edit_table: {
          archive_id: interview.archive_id,
          data: Rack::Test::UploadedFile.new(file.path, 'text/csv'), only_references: 'false'
        }
      }, project)
    end
  end

  # Verifies that a pre-check makes no database writes or deliveries and removes its copy.
  # @param parameters [Hash] Upload request
  # @param project [Project] Current project
  # @param action [Symbol] Read-only import action
  # @return [void]
  def assert_read_only_validation(parameters, project, action: :validate)
    files = Dir.glob(Rails.root.join('tmp/edit-table-*'))
    writes = []
    subscriber = ->(*event) { writes << event.last[:sql] if event.last[:sql].match?(/\A\s*(INSERT|UPDATE|DELETE)\b/i) }
    assert_no_difference 'ActionMailer::Base.deliveries.count' do
      ActiveSupport::Notifications.subscribed(subscriber, 'sql.active_record') do
        @controller.stub(:current_project, project) { post action, params: parameters }
      end
    end
    assert_empty writes
    assert_equal files, Dir.glob(Rails.root.join('tmp/edit-table-*'))
  end

end
