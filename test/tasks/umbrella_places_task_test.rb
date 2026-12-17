require 'test_helper'
require 'minitest/mock'
require 'rake'
require 'securerandom'

# Verifies the registry_entry:sync_umbrella_places rake task.
class UmbrellaPlacesTaskTest < ActiveSupport::TestCase
  # In-memory Wikidata client returning prepared entities.
  class FakeWikidataClient
    # @param entities [Hash{String => Hash}] entities keyed by Wikidata QID
    def initialize(entities)
      @entities = entities
    end

    # @param ids [Array<String>] Wikidata QIDs
    # @param languages [Array<String>] label languages
    # @return [Hash{String => Hash}] available entities keyed by QID
    def entities(ids, languages:)
      Array(ids).each_with_object({}) do |id, result|
        result[id] = @entities[id].deep_dup if @entities.key?(id)
      end
    end
  end

  def setup
    super
    @original_rake_application = Rake.application
    Rake.application = Rake::Application.new
    Rake::Task.define_task(:environment)
    load Rails.root.join('lib/tasks/registry_entry.rake')

    @umbrella = DataHelper.test_project(
      shortname: "umb#{SecureRandom.hex(2)}a",
      available_locales: ['de', 'en'],
      default_locale: 'de'
    )
    InstanceSetting.current.update!(umbrella_project: @umbrella)
    @archive = DataHelper.test_project(
      shortname: "arc#{SecureRandom.hex(2)}a",
      available_locales: ['de', 'en'],
      default_locale: 'de'
    )
    @archive.update!(
      workflow_state: 'public',
      show_references_wo_login_in_map_or_fulltext_search: true
    )
  end

  def teardown
    Rake.application = @original_rake_application
    super
  end

  test 'synchronizes umbrella places and reports counters' do
    interview = Interview.create!(
      project: @archive,
      archive_id: "#{@archive.shortname}123",
      media_type: 'audio'
    )
    entry = RegistryEntry.create!(
      project: @archive,
      workflow_state: 'public',
      latitude: 52.52,
      longitude: 13.4,
      has_geo_coords: true
    )
    RegistryName.create!(
      registry_entry: entry,
      registry_name_type: @archive.registry_name_types.find_by!(code: 'spelling'),
      name_position: 0,
      translations_attributes: [{ locale: 'de', descriptor: 'Berlin' }, { locale: 'en', descriptor: 'Berlin' }]
    )
    entry.norm_data.create!(
      norm_data_provider: NormDataProvider.find_by!(name: 'wikidata'),
      nid: 'Q64'
    )
    RegistryReference.create!(
      registry_entry: entry,
      ref_object: interview,
      ref_object_type: 'Interview',
      ref_object_id: interview.id,
      interview_id: interview.id,
      archive_id: interview.archive_id,
      workflow_state: 'checked',
      ref_position: 0
    )

    client = FakeWikidataClient.new(
      'Q64' => {
        'labels' => { 'de' => { 'value' => 'Berlin' }, 'en' => { 'value' => 'Berlin' } },
        'claims' => {
          'P17' => [{
            'rank' => 'normal',
            'mainsnak' => { 'snaktype' => 'value', 'datavalue' => { 'value' => { 'id' => 'Q183' } } }
          }]
        }
      },
      'Q183' => {
        'labels' => { 'de' => { 'value' => 'Deutschland' }, 'en' => { 'value' => 'Germany' } },
        'claims' => {}
      }
    )

    output, = WikidataClient.stub(:new, client) do
      capture_io { Rake::Task['registry_entry:sync_umbrella_places'].invoke }
    end

    assert_includes output, 'Synchronized umbrella places:'
    assert_includes output, 'places_created=1'
    places = @umbrella.registry_entries.find_by(code: 'places')
    assert places
    assert_equal 1, places.children.count
  end
end
