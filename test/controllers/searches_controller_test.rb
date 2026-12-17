require 'test_helper'
require 'minitest/mock'

class SearchesControllerTest < ActionController::TestCase
  include Devise::Test::ControllerHelpers

  test 'interview fulltext requires project access and a grant for restricted interviews' do
    project = Project.find_by!(shortname: 'test')
    interview = project.interviews.first
    interview.update!(workflow_state: 'restricted')
    reader = User.find_by!(email: 'john@example.com')

    assert_fulltext_access(nil, project, interview, :forbidden)
    assert_fulltext_access(reader, project, interview, :forbidden)
    access = UserProject.find_or_create_by!(user: reader, project: project)
    assert_fulltext_access(reader, project, interview, :forbidden)
    access.update_columns(workflow_state: 'project_access_granted')
    assert_fulltext_access(reader, project, interview, :forbidden)

    InterviewPermission.create!(user: reader, interview: interview, action_name: 'show')
    assert_fulltext_access(reader, project, interview, :success)
    other = Interview.create!(project: project, archive_id: "#{project.shortname}999",
      workflow_state: 'restricted', media_type: 'audio')
    assert_fulltext_access(reader, project, other, :forbidden)

    umbrella = Project.find_by!(shortname: 'ohd')
    InstanceSetting.current.update!(umbrella_project: umbrella)
    umbrella_access = UserProject.find_or_create_by!(user: reader, project: umbrella)
    umbrella_access.update_columns(workflow_state: 'project_access_granted')
    access.update_columns(workflow_state: 'project_access_requested')
    assert_fulltext_access(reader, umbrella, interview, :forbidden)
    access.update_columns(workflow_state: 'project_access_granted')
    assert_fulltext_access(reader, umbrella, interview, :success)
    assert_fulltext_access(reader, umbrella, other, :forbidden)
    assert_fulltext_access(User.find_by!(email: 'alice@example.com'), project, interview, :success)

    permission = Permission.find_or_create_by!(klass: 'General', action_name: 'edit')
    role = Role.create!(project: project, name: 'Search editor')
    role_permission = RolePermission.create!(role: role, permission: permission)
    UserRole.create!(user: reader, role: role)
    assert_fulltext_access(reader, umbrella, other, :success)
    assert_fulltext_access(reader, project, other, :success)
    assert_fulltext_access(reader, DataHelper.test_project(shortname: 'elsewhere'), interview, :forbidden)

    role_permission.update!(permission: Permission.find_or_create_by!(klass: 'Interview', action_name: 'show'))
    assert_fulltext_access(reader, umbrella, other, :success)
    role_permission.destroy!
    task_type = TaskType.create!(project: project, key: 'fulltext_test')
    TaskTypePermission.create!(task_type: task_type,
      permission: Permission.find_by!(klass: 'Interview', action_name: 'show'))
    other.tasks.find_by!(task_type: task_type).update_columns(user_id: reader.id)
    assert_fulltext_access(reader, umbrella, other, :success)
  end

  test 'public fulltext respects anonymous project access and rejects unknown archive IDs' do
    project = Project.find_by!(shortname: 'test')
    interview = project.interviews.first
    interview.update!(workflow_state: 'public')
    project.update!(grant_access_without_login: false, grant_project_access_instantly: false)
    assert_fulltext_access(nil, project, interview, :forbidden)
    project.update!(grant_access_without_login: true)
    assert_fulltext_access(nil, project, interview, :success)

    @controller.stub(:current_project, project) do
      assert_raises(ActiveRecord::RecordNotFound) do
        get :interview, params: { id: 'unknown', locale: 'en', format: :json }
      end
    end
  end

  test 'authorized fulltext builds scoped public-content queries and returns highlighted matches' do
    project = Project.find_by!(shortname: 'test')
    project.update!(grant_access_without_login: true)
    interview = project.interviews.first
    interview.update!(workflow_state: 'public')
    segment = interview.segments.first
    tape_number = segment.tape.number
    segment.update_columns(tape_id: nil, tape_number: tape_number)
    highlight = Object.new
    highlight.define_singleton_method(:format) { |&block| "matched #{block.call('protected')}" }
    hit = Struct.new(:instance).new(segment)
    hit.define_singleton_method(:highlights) { |*| [highlight] }
    stale_segment = Segment.find(segment.id)
    stale_segment.interview_id = -1
    stale_hit = hit.dup
    stale_hit.instance = stale_segment
    stale_hit.define_singleton_method(:highlights) { |*| [highlight] }
    queries = []
    search = lambda do |model, &block|
      queries << Sunspot.new_search(model, &block).query.to_params
      Struct.new(:hits).new(model == Segment ? [hit, stale_hit] : [])
    end
    # Stub only the external Solr execution boundary, retaining the real query DSL.
    run = ->(*) { get :interview, params: { id: interview.archive_id, fulltext: 'protected', locale: 'en', format: :json } }
    [Segment, BiographicalEntry, Photo, RegistryEntry, Annotation, Interview].each do |model|
      previous = run
      run = ->(*) { model.stub(:search, ->(&block) { search.call(model, &block) }, &previous) }
    end
    @controller.stub(:current_project, project, &run)

    assert_response :success
    payload = JSON.parse(response.body)
    assert_equal [segment.id], payload['found_segments'].pluck('id')
    assert_equal tape_number, payload['found_segments'].first['tape_nbr']
    assert_includes payload['found_segments'].first['text']['eng'], '<mark>protected</mark>'
    assert_equal 8, queries.size
    queries.each do |query|
      assert_match(/\barchive_id_\w+:#{Regexp.escape(interview.archive_id)}\b/, query[:fq].join(' '))
      assert_match(/\bworkflow_state_\w+:public\b/, query[:fq].join(' '))
    end
  end

  test 'archive and facets reject nested facet filters before querying Solr' do
    project = Project.find_by!(shortname: 'test')
    @controller.stub(:current_project, project) do
      project.stub(:search_facets_names, ['collection_id']) do
        %i[archive facets].each do |action|
          assert_raises(ActionController::BadRequest) do
            get action, params: { locale: 'en', format: :json, collection_id: { id: 1 } }
          end
        end
      end
    end
  end

  test 'fulltext map requests recheck permissions instead of sharing cached matches' do
    project = Project.find_by!(shortname: 'test')
    project.metadata_fields.create!(source: 'Interview', name: 'archive_id', map_color: '#000')
    user = User.find_by!(email: 'john@example.com')
    requests = []
    search = lambda do |request_user, *|
      requests << request_user
      Struct.new(:hits).new([])
    end
    repository = Struct.new(:combined_entries_for_map).new([])

    Rails.stub(:cache, ActiveSupport::Cache::MemoryStore.new) do
      Interview.stub(:archive_search, search) do
        RegistryEntryRepository.stub(:new, repository) do
          @controller.stub(:current_project, project) do
            [user, nil, user].each do |request_user|
              sign_out :user
              sign_in request_user if request_user
              get :map, params: { fulltext: 'protected', locale: 'en', format: :json }
              assert_response :success
            end
          end
        end
      end
    end
    assert_equal [user, nil, user], requests
  end

  test 'public interviews in unshared collections remain search results without collection identity' do
    project = DataHelper.test_project(shortname: "vis#{SecureRandom.hex(3)}a", workflow_state: 'public')
    collection = Collection.create!(project: project, name: 'Hidden collection', workflow_state: 'unshared')
    interview = Interview.create!(
      project: project, collection: collection, archive_id: "#{project.shortname}001",
      workflow_state: 'public', media_type: 'audio',
      interview_languages: [InterviewLanguage.new(language: Language.find_by!(code: 'eng'), spec: 'primary')]
    )
    results = [interview]
    results.define_singleton_method(:total_pages) { 1 }
    search = Struct.new(:results, :total).new(results, 1)

    Interview.stub(:archive_search, search) do
      @controller.stub(:current_project, project) do
        [nil, User.find_by!(email: 'john@example.com')].each do |user|
          sign_in user if user
          get :archive, params: { locale: 'en', format: :json }
          assert_response :success
          payload = JSON.parse(response.body)
          assert_equal 1, payload['results_count']
          assert_equal interview.archive_id, payload['interviews'].first['archive_id']
          assert_nil payload['interviews'].first['collection_id']
        end
      end
    end
  end

  test 'collection facets respect collection visibility' do
    umbrella = DataHelper.test_project(shortname: "fac#{SecureRandom.hex(4)}a")
    public_project = DataHelper.test_project(
      shortname: "pub#{SecureRandom.hex(4)}a",
      workflow_state: 'public'
    )
    hidden_project = DataHelper.test_project(
      shortname: "hid#{SecureRandom.hex(4)}a",
      workflow_state: 'unshared'
    )
    visible = Collection.create!(project: public_project, name: 'Visible collection', workflow_state: 'public')
    unshared = Collection.create!(project: public_project, name: 'Private collection', workflow_state: 'unshared')
    cross_project = Collection.create!(project: hidden_project, name: 'Hidden project collection', workflow_state: 'public')
    subfacets = [visible, unshared, cross_project].to_h do |collection|
      [collection.id.to_s, { name: { en: collection.name }, count: 1 }]
    end
    facet_data = { collection_id: { subfacets: subfacets }, media_type: { subfacets: { video: { count: 1 } } } }

    Interview.stub(:archive_search, Object.new) do
      umbrella.stub(:updated_search_facets, ->(*) { facet_data.deep_dup }) do
        @controller.stub(:current_project, umbrella) do
          get :facets, params: { locale: 'en', format: :json }
          assert_response :success
          anonymous_facets = JSON.parse(response.body).fetch('facets')
          assert_equal [visible.id.to_s], anonymous_facets.dig('collection_id', 'subfacets').keys
          assert anonymous_facets.key?('media_type')

          sign_in User.find_by!(email: 'john@example.com')
          get :facets, params: { locale: 'en', format: :json }
          assert_response :success
          reader_facets = JSON.parse(response.body).fetch('facets')
          assert_equal [visible.id.to_s], reader_facets.dig('collection_id', 'subfacets').keys

          sign_in User.find_by!(email: 'alice@example.com')
          get :facets, params: { locale: 'en', format: :json }
          assert_response :success
          authorized_facets = JSON.parse(response.body).fetch('facets')
          assert_includes authorized_facets.dig('collection_id', 'subfacets').keys, unshared.id.to_s
          assert_includes authorized_facets.dig('collection_id', 'subfacets').keys, cross_project.id.to_s
        end
      end
    end
  end

  test 'suggestion archive IDs use separate global and project cache namespaces' do
    project = DataHelper.test_project(shortname: 'global')
    cache = ActiveSupport::Cache::MemoryStore.new
    computations = 0
    archive_ids = ->(*) { computations += 1; ["archive#{computations}"] }
    dropdown = { all_interviews_titles: [], all_interviews_pseudonyms: [] }
    @request.host = URI.parse(OHD_DOMAIN).host
    @request.port = URI.parse(OHD_DOMAIN).port

    Rails.stub(:cache, cache) do
      Interview.stub(:dropdown_search_values, dropdown) do
        Interview.stub(:archive_ids_by_alphabetical_order, archive_ids) do
          @controller.stub(:current_project, project) do
            get :suggestions, params: { locale: 'en', format: :json }
            assert_response :success
            assert_equal ['archive1'], JSON.parse(response.body)['sorted_archive_ids']
          end
          @controller.stub(:current_project, nil) do
            2.times do
              get :suggestions, params: { locale: 'en', format: :json }
              assert_response :success
              assert_equal ['archive2'], JSON.parse(response.body)['sorted_archive_ids']
            end
          end
        end
      end
    end

    suffix = "sorted_archive_ids-#{Interview.maximum(:created_at)}"
    assert cache.exist?("global-#{suffix}")
    assert cache.exist?("project-#{project.id}-#{suffix}")
    assert_equal 2, computations
  end

  test 'umbrella map references use the places subtree without reference type filtering' do
    umbrella = Project.find_by!(shortname: 'ohd')
    root = umbrella.root_registry_entry
    places = RegistryEntry.create!(project: umbrella, code: 'places', workflow_state: 'public')
    RegistryHierarchy.create!(ancestor: root, descendant: places)
    country = RegistryEntry.create!(project: umbrella, workflow_state: 'public')
    RegistryHierarchy.create!(ancestor: places, descendant: country)
    place = RegistryEntry.create!(project: umbrella, workflow_state: 'public')
    RegistryHierarchy.create!(ancestor: country, descendant: place)

    calls = []
    repository = Object.new
    repository.define_singleton_method(:map_interview_references_for) do |ids, _person_ids, _interview_ids, _scope, all_reference_types:|
      calls << [:interview, Array(ids).sort, all_reference_types]
      []
    end
    repository.define_singleton_method(:map_segment_references_for) do |ids, _interview_ids, _scope|
      calls << [:segment, Array(ids).sort, nil]
      []
    end
    search = Struct.new(:hits).new([])

    Interview.stub(:archive_search, search) do
      RegistryReferenceRepository.stub(:new, repository) do
        @controller.stub(:current_project, umbrella) do
          get :map_references, params: { id: places.id, locale: 'en', format: :json }
          assert_response :success
          payload = JSON.parse(response.body)
          assert_equal [], payload['interview_references']
          assert_equal [], payload['segment_references']
          assert_equal [
            [:interview, [places.id, country.id, place.id].sort, true],
            [:segment, [places.id, country.id, place.id].sort, nil]
          ], calls

          calls.clear
          get :map_references, params: { id: country.id, locale: 'en', format: :json }
          assert_response :success
          assert_equal [
            [:interview, [country.id, place.id].sort, true],
            [:segment, [country.id, place.id].sort, nil]
          ], calls
        end
      end
    end
  end

  test 'umbrella map reference types are empty' do
    umbrella = Project.find_by!(shortname: 'ohd')
    @controller.stub(:current_project, umbrella) do
      get :map_reference_types, params: { locale: 'en', format: :json }
      assert_response :success
      assert_equal [], JSON.parse(response.body)
    end
  end

  test 'umbrella map entries are restricted to the places subtree' do
    umbrella = Project.find_by!(shortname: 'ohd')
    umbrella.metadata_fields.create!(source: 'Interview', name: 'archive_id', map_color: '#000')
    root = umbrella.root_registry_entry
    places = RegistryEntry.create!(project: umbrella, code: 'places', workflow_state: 'public')
    RegistryHierarchy.create!(ancestor: root, descendant: places)
    country = RegistryEntry.create!(project: umbrella, workflow_state: 'public')
    RegistryHierarchy.create!(ancestor: places, descendant: country)

    captured = nil
    repository = Struct.new(:combined_entries_for_map).new([])
    new_repository = lambda do |_project_id, _person_ids, _interview_ids, _scope, registry_entry_ids:, all_reference_types:|
      captured = { registry_entry_ids: Array(registry_entry_ids).sort, all_reference_types: all_reference_types }
      repository
    end
    search = Struct.new(:hits).new([])

    Rails.stub(:cache, ActiveSupport::Cache::MemoryStore.new) do
      Interview.stub(:archive_search, search) do
        RegistryEntryRepository.stub(:new, new_repository) do
          @controller.stub(:current_project, umbrella) do
            get :map, params: { locale: 'en', format: :json }
            assert_response :success
            assert_equal [places.id, country.id].sort, captured[:registry_entry_ids]
            assert_equal true, captured[:all_reference_types]
          end
        end
      end
    end
  end

  test 'non-umbrella map reference types return configured map types' do
    project = Project.find_by!(shortname: 'test')
    registry_reference_type = RegistryReferenceType.create!(
      project: project,
      name: 'Birth place',
      code: "birth_#{SecureRandom.hex(2)}"
    )
    MetadataField.create!(
      project: project,
      source: 'RegistryReferenceType',
      ref_object_type: 'Person',
      registry_reference_type: registry_reference_type,
      use_in_map_search: true,
      map_color: '#123456',
      label: 'Birth place'
    )

    @controller.stub(:current_project, project) do
      get :map_reference_types, params: { locale: 'en', format: :json }
      assert_response :success
      payload = JSON.parse(response.body)
      assert_equal 1, payload.size
      assert_equal registry_reference_type.id, payload.first['id']
      assert_equal 'Birth place', payload.first['name']
      assert_equal '#123456', payload.first['color']
    end
  end

  private

  # Checks both response formats and rejects content queries before they execute.
  #
  # @param user [User, nil] Requesting user
  # @param project [Project] Request project context
  # @param interview [Interview] Requested interview
  # @param status [Symbol] Expected response status
  # @return [void]
  def assert_fulltext_access(user, project, interview, status)
    sign_out :user
    sign_in user if user
    @controller.send(:pundit_reset!)
    searches = []
    search = lambda do |*args|
      flunk 'Unauthorized request executed a content search' unless status == :success
      searches << args
      Struct.new(:hits).new([])
    end

    @controller.stub(:current_project, project) do
      @controller.stub(:search, search) do
        (status == :success ? [:json] : [:json, :html]).each do |format|
          get :interview, params: { id: interview.archive_id, fulltext: 'protected', locale: 'en', format: format }
          assert_response status
          if status == :success
            assert_equal 8, searches.size if format == :json
            assert_equal [], JSON.parse(response.body)['found_segments'] if format == :json
          elsif format == :json
            assert_equal({ 'msg' => 'not_authorized' }, JSON.parse(response.body))
          end
        end
      end
    end
  end
end
