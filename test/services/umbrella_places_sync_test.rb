require 'test_helper'
require 'securerandom'

# Verifies synchronization of the umbrella places registry subtree.
class UmbrellaPlacesSyncTest < ActiveSupport::TestCase
  # In-memory Wikidata client returning prepared entity hashes.
  class FakeWikidataClient
    attr_reader :requested_ids

    # @param entities [Hash{String => Hash}] entities keyed by Wikidata QID
    def initialize(entities)
      @entities = entities
      @requested_ids = []
    end

    # Returns the requested subset of prepared entities.
    #
    # @param ids [Array<String>] Wikidata QIDs
    # @param languages [Array<String>] requested label languages
    # @return [Hash{String => Hash}] available entities keyed by QID
    def entities(ids, languages:)
      @requested_ids.concat(Array(ids))
      Array(ids).each_with_object({}) do |id, result|
        result[id] = @entities[id].deep_dup if @entities.key?(id)
      end
    end
  end

  def setup
    super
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
    @interview = Interview.create!(
      project: @archive,
      archive_id: "#{@archive.shortname}123",
      media_type: 'audio'
    )
  end

  test 'creates places entry below root and country and place tree from qualifying archive entries' do
    create_archive_entry(wikidata_id: 'Q64', names: { de: 'Berlin', en: 'Berlin' })
    client = FakeWikidataClient.new(wikidata_entities)

    stats = UmbrellaPlacesSync.perform(umbrella: @umbrella, wikidata_client: client)

    root = @umbrella.root_registry_entry
    places = @umbrella.registry_entries.find_by(code: 'places')
    assert places
    assert RegistryHierarchy.exists?(ancestor_id: root.id, descendant_id: places.id)
    places_name = places.registry_names.first
    assert_equal 'Orte', places_name.descriptor_without_fallback('de')
    assert_equal 'Places', places_name.descriptor_without_fallback('en')

    country = places.children.find { |entry| wikidata_id_of(entry) == 'Q183' }
    assert country
    assert_equal 'Deutschland', country.registry_names.first.descriptor_without_fallback('de')
    assert_equal 'Germany', country.registry_names.first.descriptor_without_fallback('en')

    place = country.children.find { |entry| wikidata_id_of(entry) == 'Q64' }
    assert place
    assert_equal 'Berlin', place.registry_names.first.descriptor_without_fallback('de')
    assert_in_delta 52.52, place.latitude.to_f, 0.001
    assert_in_delta 13.4, place.longitude.to_f, 0.001
    assert place.has_geo_coords

    assert_equal 1, stats[:places_entry_created]
    assert_equal 1, stats[:countries_created]
    assert_equal 1, stats[:places_created]
    assert_equal 1, stats[:countries_synced]
    assert_equal 1, stats[:places_synced]
  end

  test 'is idempotent and removes stale entries' do
    entry = create_archive_entry(wikidata_id: 'Q64', names: { de: 'Berlin', en: 'Berlin' })
    create_archive_entry(wikidata_id: 'Q65', names: { de: 'Hamburg', en: 'Hamburg' })
    client = FakeWikidataClient.new(wikidata_entities)

    first_stats = UmbrellaPlacesSync.perform(umbrella: @umbrella, wikidata_client: client)
    places = @umbrella.registry_entries.find_by(code: 'places')
    country = places.children.find { |candidate| wikidata_id_of(candidate) == 'Q183' }
    assert_equal 2, country.children.count

    entry.registry_references.destroy_all
    second_stats = UmbrellaPlacesSync.perform(umbrella: @umbrella, wikidata_client: client)

    assert_equal 0, second_stats[:places_entry_created]
    assert_equal 0, second_stats[:countries_created]
    assert_equal 0, second_stats[:places_created]
    assert_equal 0, second_stats[:places_updated]
    assert_equal 1, second_stats[:entries_removed]
    assert_equal places.id, @umbrella.registry_entries.find_by(code: 'places').id
    assert_equal country.id, places.children.find { |candidate| wikidata_id_of(candidate) == 'Q183' }.id
    remaining_country = places.children.find { |candidate| wikidata_id_of(candidate) == 'Q183' }
    assert_equal ['Q65'], remaining_country.children.map { |candidate| wikidata_id_of(candidate) }
    assert_equal 2, first_stats[:places_created]
  end

  test 'does not create a country as its own place child and inherits country references' do
    country_entry = create_archive_entry(
      wikidata_id: 'Q183',
      names: { de: 'Deutschland', en: 'Germany' }
    )
    entities = {
      'Q183' => {
        'labels' => { 'de' => { 'value' => 'Deutschland' }, 'en' => { 'value' => 'Germany' } },
        'claims' => { 'P17' => [claim_entity('Q183')] }
      }
    }
    client = FakeWikidataClient.new(entities)

    stats = UmbrellaPlacesSync.perform(umbrella: @umbrella, wikidata_client: client)

    places = @umbrella.registry_entries.find_by(code: 'places')
    country = places.children.find { |candidate| wikidata_id_of(candidate) == 'Q183' }
    assert country
    assert_empty country.children
    assert_equal 0, stats[:places_created]
    assert_equal 1, stats[:countries_created]

    references = country.registry_references.reload
    assert_equal 1, references.size
    source_reference = country_entry.registry_references.first
    assert_equal @interview.id, references.first.interview_id
    assert_equal source_reference.ref_object_type, references.first.ref_object_type
    assert_equal source_reference.ref_object_id, references.first.ref_object_id
    assert_equal source_reference.archive_id, references.first.archive_id
    assert_equal source_reference.workflow_state, references.first.workflow_state
    assert_equal 1, stats[:references_created]
    assert_equal 1, country.reload.registry_references_count

    stale_child = RegistryEntry.create!(project: @umbrella, workflow_state: 'public')
    stale_child.norm_data.create!(
      norm_data_provider: NormDataProvider.find_by!(name: 'wikidata'),
      nid: 'Q183'
    )
    RegistryHierarchy.create!(ancestor_id: country.id, descendant_id: stale_child.id)

    second_stats = UmbrellaPlacesSync.perform(umbrella: @umbrella, wikidata_client: client)

    assert_equal 1, second_stats[:entries_removed]
    assert_empty country.reload.children
    assert_equal 0, second_stats[:references_created]
  end

  test 'inherits registry references from archive originals on places' do
    first_entry = create_archive_entry(wikidata_id: 'Q64', names: { de: 'Berlin', en: 'Berlin' })
    second_interview = Interview.create!(
      project: @archive,
      archive_id: "#{@archive.shortname}124",
      media_type: 'audio'
    )
    second_entry = create_archive_entry(
      wikidata_id: 'Q64',
      names: { de: 'Berlin', en: 'Berlin' },
      interview: second_interview
    )
    client = FakeWikidataClient.new(wikidata_entities)

    stats = UmbrellaPlacesSync.perform(umbrella: @umbrella, wikidata_client: client)

    places = @umbrella.registry_entries.find_by(code: 'places')
    country = places.children.find { |candidate| wikidata_id_of(candidate) == 'Q183' }
    place = country.children.find { |candidate| wikidata_id_of(candidate) == 'Q64' }
    references = place.registry_references.reload
    assert_equal 2, references.size
    assert_equal [@interview.id, second_interview.id].sort, references.map(&:interview_id).sort
    assert references.all? { |reference| reference.registry_entry_id == place.id }
    assert_equal 2, stats[:references_created]
    assert_equal 2, place.reload.registry_references_count

    first_entry.registry_references.destroy_all
    second_stats = UmbrellaPlacesSync.perform(umbrella: @umbrella, wikidata_client: client)

    assert_equal 1, second_stats[:references_removed]
    assert_equal 0, second_stats[:references_created]
    assert_equal 0, second_stats[:references_updated]
    assert_equal [second_interview.id], place.registry_references.reload.map(&:interview_id)
    assert_equal 1, second_entry.registry_references.count
  end

  test 'resolves countries through the P131 administrative hierarchy' do
    create_archive_entry(wikidata_id: 'Q100', names: { de: 'Mitte', en: 'Mitte' })
    entities = wikidata_entities.merge(
      'Q100' => {
        'labels' => { 'de' => { 'value' => 'Mitte' }, 'en' => { 'value' => 'Mitte' } },
        'claims' => { 'P131' => [claim_entity('Q200')] }
      },
      'Q200' => {
        'labels' => { 'de' => { 'value' => 'Berlin' }, 'en' => { 'value' => 'Berlin' } },
        'claims' => { 'P17' => [claim_entity('Q183')] }
      }
    )
    client = FakeWikidataClient.new(entities)

    UmbrellaPlacesSync.perform(umbrella: @umbrella, wikidata_client: client)

    places = @umbrella.registry_entries.find_by(code: 'places')
    country = places.children.find { |candidate| wikidata_id_of(candidate) == 'Q183' }
    assert country
    assert_includes country.children.map { |candidate| wikidata_id_of(candidate) }, 'Q100'
    assert_includes client.requested_ids, 'Q200'
  end

  test 'ignores entries that do not satisfy all criteria' do
    create_archive_entry(wikidata_id: 'Q64', names: { de: 'Berlin', en: 'Berlin' })

    excluded_project = DataHelper.test_project(
      shortname: "exc#{SecureRandom.hex(2)}a",
      available_locales: ['de', 'en'],
      default_locale: 'de'
    )
    excluded_project.update!(
      workflow_state: 'public',
      show_references_wo_login_in_map_or_fulltext_search: false
    )
    excluded_interview = Interview.create!(
      project: excluded_project,
      archive_id: "#{excluded_project.shortname}123",
      media_type: 'audio'
    )
    create_archive_entry(
      project: excluded_project,
      interview: excluded_interview,
      wikidata_id: 'Q65',
      names: { de: 'Hamburg', en: 'Hamburg' }
    )

    create_archive_entry(wikidata_id: 'Q66', names: { de: 'Kiel', en: 'Kiel' }, workflow_state: 'preliminary')
    create_archive_entry(wikidata_id: 'Q67', names: { de: 'Bonn', en: 'Bonn' }, with_interview: false)
    create_archive_entry(
      wikidata_id: 'Q68',
      names: { de: 'Mainz', en: 'Mainz' },
      provider_name: 'gnd'
    )

    entities = wikidata_entities.merge(
      'Q65' => { 'labels' => { 'de' => { 'value' => 'Hamburg' } }, 'claims' => { 'P17' => [claim_entity('Q183')] } },
      'Q66' => { 'labels' => { 'de' => { 'value' => 'Kiel' } }, 'claims' => { 'P17' => [claim_entity('Q183')] } },
      'Q67' => { 'labels' => { 'de' => { 'value' => 'Bonn' } }, 'claims' => { 'P17' => [claim_entity('Q183')] } },
      'Q68' => { 'labels' => { 'de' => { 'value' => 'Mainz' } }, 'claims' => { 'P17' => [claim_entity('Q183')] } }
    )
    client = FakeWikidataClient.new(entities)

    stats = UmbrellaPlacesSync.perform(umbrella: @umbrella, wikidata_client: client)

    places = @umbrella.registry_entries.find_by(code: 'places')
    country = places.children.find { |candidate| wikidata_id_of(candidate) == 'Q183' }
    assert_equal ['Q64'], country.children.map { |candidate| wikidata_id_of(candidate) }
    assert_equal 1, stats[:places_synced]
    assert_equal ['Q183', 'Q64'], client.requested_ids.uniq.sort
  end

  test 'still creates places entry when no candidates exist' do
    client = FakeWikidataClient.new({})

    stats = UmbrellaPlacesSync.perform(umbrella: @umbrella, wikidata_client: client)

    places = @umbrella.registry_entries.find_by(code: 'places')
    assert places
    assert RegistryHierarchy.exists?(ancestor_id: @umbrella.root_registry_entry.id, descendant_id: places.id)
    assert_equal 0, stats[:places_synced]
    assert_empty client.requested_ids
  end

  private

  # Creates a registry entry in an archive project with norm data and reference.
  #
  # @param wikidata_id [String, nil] Wikidata QID stored as norm datum
  # @param names [Hash{String => String}] locale => descriptor
  # @param latitude [Float, nil] latitude
  # @param longitude [Float, nil] longitude
  # @param workflow_state [String] registry entry workflow state
  # @param project [Project] archive project
  # @param interview [Interview] referenced interview
  # @param with_interview [Boolean] whether to create a registry reference
  # @param provider_name [String] norm data provider name
  # @return [RegistryEntry] created archive entry
  def create_archive_entry(wikidata_id:, names:, latitude: 52.52, longitude: 13.4,
                           workflow_state: 'public', project: @archive, interview: @interview,
                           with_interview: true, provider_name: 'wikidata')
    entry = RegistryEntry.create!(
      project: project,
      workflow_state: workflow_state,
      latitude: latitude,
      longitude: longitude,
      has_geo_coords: latitude.present? && longitude.present?,
      list_priority: 0
    )
    name_type = project.registry_name_types.find_by(code: 'spelling') || project.registry_name_types.first
    RegistryName.create!(
      registry_entry: entry,
      registry_name_type: name_type,
      name_position: 0,
      translations_attributes: names.map { |locale, descriptor| { locale: locale, descriptor: descriptor } }
    )
    if wikidata_id.present?
      provider = NormDataProvider.where('LOWER(name) = ?', provider_name).first
      entry.norm_data.create!(norm_data_provider: provider, nid: wikidata_id)
    end
    if with_interview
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
    end
    entry
  end

  # @param entry [RegistryEntry] registry entry
  # @return [String, nil] Wikidata QID stored on the entry
  def wikidata_id_of(entry)
    provider = NormDataProvider.where('LOWER(name) = ?', 'wikidata').first
    entry.norm_data.find { |datum| datum.norm_data_provider_id == provider.id }&.nid
  end

  # @return [Hash{String => Hash}] Wikidata entity fixtures for Berlin and Germany
  def wikidata_entities
    {
      'Q64' => {
        'labels' => { 'de' => { 'value' => 'Berlin' }, 'en' => { 'value' => 'Berlin' } },
        'claims' => {
          'P17' => [claim_entity('Q183')],
          'P625' => [claim_coordinates(52.52, 13.4)]
        }
      },
      'Q65' => {
        'labels' => { 'de' => { 'value' => 'Hamburg' }, 'en' => { 'value' => 'Hamburg' } },
        'claims' => { 'P17' => [claim_entity('Q183')] }
      },
      'Q183' => {
        'labels' => { 'de' => { 'value' => 'Deutschland' }, 'en' => { 'value' => 'Germany' } },
        'claims' => {}
      }
    }
  end

  # @param qid [String] referenced Wikidata QID
  # @return [Hash] Wikidata statement claiming an entity
  def claim_entity(qid)
    {
      'rank' => 'normal',
      'mainsnak' => {
        'snaktype' => 'value',
        'datavalue' => { 'value' => { 'id' => qid } }
      }
    }
  end

  # @param latitude [Float] latitude
  # @param longitude [Float] longitude
  # @return [Hash] Wikidata statement claiming coordinates
  def claim_coordinates(latitude, longitude)
    {
      'rank' => 'normal',
      'mainsnak' => {
        'snaktype' => 'value',
        'datavalue' => { 'value' => { 'latitude' => latitude, 'longitude' => longitude } }
      }
    }
  end
end
