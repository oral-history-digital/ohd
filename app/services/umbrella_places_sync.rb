# Synchronizes the `places` registry subtree of the umbrella project.
#
# The subtree contains the `places` entry below the umbrella root, one child
# entry per country, and the Wikidata places of qualifying public archive
# registry entries below their country. Qualifying archive entries belong to a
# public project with `show_references_wo_login_in_map_or_fulltext_search`
# enabled, are public themselves, have a Wikidata norm datum, and are referenced
# by at least one interview. Countries and places inherit the registry
# references of their original archive registry entries.
class UmbrellaPlacesSync < ApplicationService
  PLACES_CODE = 'places'.freeze
  WIKIDATA_PROVIDER = 'wikidata'.freeze
  MAX_ADMIN_HIERARCHY_DEPTH = 3
  CODE_CLAIM = 'P131'.freeze
  COUNTRY_CLAIM = 'P17'.freeze
  COORDINATE_CLAIM = 'P625'.freeze
  INHERITED_REFERENCE_ATTRIBUTES = %w[
    interview_id ref_object_type ref_object_id registry_reference_type_id
    archive_id original_descriptor ref_details ref_comments ref_info
    workflow_state ref_position
  ].freeze

  DEFAULT_PLACES_TRANSLATIONS = {
    'de' => 'Orte',
    'en' => 'Places',
    'ru' => 'Места',
    'el' => 'Τόποι',
    'es' => 'Lugares',
    'uk' => 'Місцевості',
    'ar' => 'الأماكن',
    'tr' => 'Yerler',
    'nl' => 'Plaatsen'
  }.freeze

  # @param umbrella [Project] umbrella project whose places subtree is maintained
  # @param wikidata_client [WikidataClient] client used for Wikidata lookups
  def initialize(umbrella: Project.umbrella, wikidata_client: WikidataClient.new)
    @umbrella = umbrella
    @wikidata_client = wikidata_client
  end

  # Rebuilds the managed places subtree in a database transaction.
  #
  # Wikidata is queried before opening the transaction so API failures leave
  # the existing subtree untouched. Existing entries are matched by their
  # Wikidata norm datum, updated in place, and stale entries below places are
  # removed.
  #
  # @return [Hash{Symbol => Integer}] synchronization counters
  # @raise [ArgumentError] if the umbrella project or its root entry is missing
  # @raise [RuntimeError] if the Wikidata norm data provider is missing
  # @raise [WikidataClient::Error] if Wikidata cannot be queried
  def perform
    raise ArgumentError, 'No umbrella project configured' unless umbrella
    root = umbrella.root_registry_entry
    raise ArgumentError, 'Umbrella project has no root registry entry' unless root

    languages = available_locales
    candidates = candidate_entries
    candidates_by_qid = group_candidates_by_wikidata_id(candidates)

    entities = {}
    country_by_place = {}
    if candidates_by_qid.any?
      entities = wikidata_client.entities(candidates_by_qid.keys, languages: languages).dup
      country_by_place = resolve_countries(candidates_by_qid.keys, entities, languages)
      country_qids = country_by_place.values.uniq
      missing_country_qids = country_qids - entities.keys
      if missing_country_qids.any?
        entities.merge!(wikidata_client.entities(missing_country_qids, languages: languages))
      end
    end

    stats = {
      places_entry_created: 0,
      countries_synced: 0,
      countries_created: 0,
      countries_updated: 0,
      places_synced: 0,
      places_created: 0,
      places_updated: 0,
      entries_removed: 0,
      references_created: 0,
      references_updated: 0,
      references_removed: 0
    }

    ActiveRecord::Base.transaction do
      places_entry = ensure_places_entry(root, places_translations_for(languages), stats)
      sync_subtree(
        places_entry,
        candidates_by_qid,
        country_by_place,
        entities,
        languages,
        stats
      )
    end
    stats
  end

  private

  attr_reader :umbrella, :wikidata_client

  # Returns registry entries from public archives that qualify for the places tree.
  #
  # @return [Array<RegistryEntry>] qualifying archive registry entries
  def candidate_entries
    RegistryEntry
      .joins(:project)
      .joins('INNER JOIN norm_data candidate_norm_data ON candidate_norm_data.registry_entry_id = registry_entries.id')
      .joins('INNER JOIN norm_data_providers candidate_norm_data_providers ON candidate_norm_data_providers.id = candidate_norm_data.norm_data_provider_id')
      .where('LOWER(candidate_norm_data_providers.name) = ?', WIKIDATA_PROVIDER)
      .where("candidate_norm_data.nid IS NOT NULL AND candidate_norm_data.nid <> ''")
      .where(
        projects: {
          workflow_state: 'public',
          show_references_wo_login_in_map_or_fulltext_search: true
        }
      )
      .where(registry_entries: { workflow_state: 'public' })
      .where.not(projects: { id: umbrella.id })
      .where(<<~SQL.squish)
        EXISTS (
          SELECT 1
          FROM registry_references candidate_references
          WHERE candidate_references.registry_entry_id = registry_entries.id
            AND candidate_references.interview_id IS NOT NULL
        )
      SQL
      .includes(:norm_data, :registry_references, registry_names: :translations)
      .distinct
      .to_a
  end

  # Groups candidate entries by their Wikidata QID so duplicates across archives
  # are represented by a single umbrella place entry.
  #
  # @param candidates [Array<RegistryEntry>] qualifying archive entries
  # @return [Hash{String => Array<RegistryEntry>}] candidates keyed by Wikidata QID
  def group_candidates_by_wikidata_id(candidates)
    provider_id = wikidata_provider.id
    grouped = Hash.new { |hash, key| hash[key] = [] }
    candidates.each do |entry|
      datum = entry.norm_data.find do |norm_datum|
        norm_datum.norm_data_provider_id == provider_id && norm_datum.nid.present?
      end
      next unless datum
      grouped[datum.nid.to_s.strip] << entry
    end
    grouped
  end

  # Resolves the Wikidata country for each place using P17 or the P131 chain.
  #
  # Fetched parent entities are merged into the provided entities hash.
  #
  # @param place_qids [Array<String>] Wikidata place QIDs
  # @param entities [Hash{String => Hash}] preloaded Wikidata entities (mutated)
  # @param languages [Array<String>] label languages for additional fetches
  # @return [Hash{String => String}] place QID => country QID
  def resolve_countries(place_qids, entities, languages)
    country_by_place = {}
    pending = {}

    place_qids.each do |place_qid|
      entity = entities[place_qid]
      next unless entity
      country = claim_entity_ids(entity, COUNTRY_CLAIM).first
      if country
        country_by_place[place_qid] = country
      else
        parents = claim_entity_ids(entity, CODE_CLAIM)
        pending[place_qid] = parents if parents.any?
      end
    end

    depth = 0
    visited = {}
    while pending.any? && depth < MAX_ADMIN_HIERARCHY_DEPTH
      missing_ids = pending.values.flatten.uniq - entities.keys
      if missing_ids.any?
        entities.merge!(wikidata_client.entities(missing_ids, languages: languages))
      end

      next_pending = {}
      pending.each do |place_qid, parent_qids|
        country = nil
        expanded_parents = []
        parent_qids.each do |parent_qid|
          visit_key = [place_qid, parent_qid]
          next if visited[visit_key]
          visited[visit_key] = true

          parent_entity = entities[parent_qid]
          next unless parent_entity
          country = claim_entity_ids(parent_entity, COUNTRY_CLAIM).first
          break if country
          expanded_parents.concat(claim_entity_ids(parent_entity, CODE_CLAIM))
        end

        if country
          country_by_place[place_qid] = country
        elsif expanded_parents.any?
          next_pending[place_qid] = expanded_parents.uniq
        end
      end

      pending = next_pending
      depth += 1
    end

    country_by_place
  end

  # Ensures the umbrella places entry exists below the root and carries the
  # configured translations in all available locales.
  #
  # @param root [RegistryEntry] umbrella root entry
  # @param translations [Hash{String => String}] locale => descriptor
  # @param stats [Hash{Symbol => Integer}] counters updated in place
  # @return [RegistryEntry] umbrella places entry
  def ensure_places_entry(root, translations, stats)
    places = umbrella.registry_entries.find_by(code: PLACES_CODE)
    if places.nil?
      places = RegistryEntry.create!(
        project_id: umbrella.id,
        code: PLACES_CODE,
        workflow_state: 'public',
        list_priority: false
      )
      stats[:places_entry_created] += 1
    elsif places.workflow_state != 'public' || places.list_priority != false
      places.update!(workflow_state: 'public', list_priority: false)
    end

    ensure_hierarchy(root, places)
    update_entry_names(places, translations, umbrella_name_type)
    places
  end

  # Creates, updates, and prunes country and place entries below places.
  #
  # @param places_entry [RegistryEntry] umbrella places entry
  # @param candidates_by_qid [Hash{String => Array<RegistryEntry>}] archive candidates
  # @param country_by_place [Hash{String => String}] place QID => country QID
  # @param entities [Hash{String => Hash}] Wikidata entities
  # @param languages [Array<String>] available project locales
  # @param stats [Hash{Symbol => Integer}] counters updated in place
  # @return [void]
  def sync_subtree(places_entry, candidates_by_qid, country_by_place, entities, languages, stats)
    existing_countries = places_entry.children.includes(:norm_data, :registry_references).to_a
    existing_country_ids = existing_countries.map(&:id)
    existing_places = existing_places_for(existing_country_ids)
    existing_countries_by_nid = index_by_wikidata_nid(existing_countries)
    existing_places_by_nid = index_by_wikidata_nid(existing_places)
    name_type = umbrella_name_type

    place_qids_by_country = country_by_place.group_by { |_place_qid, country_qid| country_qid }
    desired_country_entries = {}
    desired_place_entries = {}

    place_qids_by_country.each do |country_qid, pairs|
      country_entry = existing_countries_by_nid[country_qid]
      country_names = names_for_entity(entities[country_qid], languages, fallback_label: country_qid)
      if country_entry
        names_changed = update_entry_names(country_entry, country_names, name_type)
        stats[:countries_updated] += 1 if names_changed
      else
        country_entry = create_entry(
          names: country_names,
          name_type: name_type,
          wikidata_id: country_qid
        )
        stats[:countries_created] += 1
      end
      desired_country_entries[country_qid] = country_entry
      ensure_hierarchy(places_entry, country_entry)
      sync_inherited_references(country_entry, candidates_by_qid[country_qid], stats)

      pairs.each do |place_qid, _country_qid|
        next if place_qid == country_qid
        candidate_entries = candidates_by_qid[place_qid] || []
        entity = entities[place_qid]
        names = names_for_entity(
          entity,
          languages,
          fallback_entries: candidate_entries,
          fallback_label: place_qid
        )
        latitude, longitude = coordinates_for(candidate_entries, entity)
        place_entry = existing_places_by_nid[place_qid]
        if place_entry
          attributes_changed = update_entry_attributes(place_entry, latitude, longitude)
          names_changed = update_entry_names(place_entry, names, name_type)
          stats[:places_updated] += 1 if attributes_changed || names_changed
        else
          place_entry = create_entry(
            names: names,
            name_type: name_type,
            wikidata_id: place_qid,
            latitude: latitude,
            longitude: longitude
          )
          stats[:places_created] += 1
        end
        desired_place_entries[place_qid] = place_entry
        ensure_hierarchy(country_entry, place_entry)
        sync_inherited_references(place_entry, candidate_entries, stats)
      end
    end

    remove_outdated_parent_links(
      existing_country_ids,
      desired_country_entries,
      desired_place_entries,
      country_by_place
    )
    prune_stale_entries(
      existing_places,
      existing_countries,
      desired_place_entries.values.map(&:id),
      desired_country_entries.values.map(&:id),
      stats
    )

    stats[:countries_synced] = desired_country_entries.size
    stats[:places_synced] = desired_place_entries.size
  end

  # Loads existing place entries below the given country entries.
  #
  # @param country_ids [Array<Integer>] existing country entry IDs
  # @return [Array<RegistryEntry>] existing place entries
  def existing_places_for(country_ids)
    return [] if country_ids.empty?
    place_ids = RegistryHierarchy.where(ancestor_id: country_ids).select(:descendant_id)
    RegistryEntry.where(id: place_ids)
                 .includes(:norm_data, :registry_references, registry_names: :translations)
                 .to_a
  end

  # Mirrors the registry references of the original archive entries on an
  # umbrella country or place entry.
  #
  # Existing inherited references are updated or deleted when the archive
  # reference changes or disappears. References are deduplicated by interview,
  # reference object, and reference type.
  #
  # @param target_entry [RegistryEntry] umbrella country or place entry
  # @param source_entries [Array<RegistryEntry>] original archive registry entries
  # @param stats [Hash{Symbol => Integer}] counters updated in place
  # @return [void]
  def sync_inherited_references(target_entry, source_entries, stats)
    desired_by_key = inherited_reference_attributes(source_entries)
      .index_by { |attributes| reference_key(attributes) }
    existing_by_key = target_entry.registry_references.to_a
      .group_by { |reference| reference_key(reference.attributes) }

    existing_by_key.each do |key, references|
      wanted = desired_by_key[key]
      if wanted.nil?
        references.each do |reference|
          reference.destroy!
          stats[:references_removed] += 1
        end
        next
      end

      keep, *duplicates = references
      duplicates.each do |reference|
        reference.destroy!
        stats[:references_removed] += 1
      end
      next unless reference_attributes_changed?(keep, wanted)
      keep.update!(wanted)
      stats[:references_updated] += 1
    end

    desired_by_key.each do |key, attributes|
      next if existing_by_key.key?(key)
      target_entry.registry_references.create!(attributes)
      stats[:references_created] += 1
    end
  end

  # Builds deduplicated registry reference attributes from archive entries.
  #
  # @param source_entries [Array<RegistryEntry>] original archive registry entries
  # @return [Array<Hash{String => Object}>] attributes for inherited references
  def inherited_reference_attributes(source_entries)
    seen = {}
    Array(source_entries).flat_map { |entry| entry.registry_references.to_a }
      .sort_by(&:id)
      .each_with_object([]) do |reference, result|
        attributes = reference.attributes.slice(*INHERITED_REFERENCE_ATTRIBUTES)
        key = reference_key(attributes)
        next if seen[key]
        seen[key] = true
        result << attributes
      end
  end

  # Identifies a registry reference independently of its registry entry and
  # position.
  #
  # @param attributes [Hash] registry reference attributes
  # @return [Array] identity key
  def reference_key(attributes)
    attrs = attributes.respond_to?(:attributes) ? attributes.attributes : attributes
    [
      attrs['interview_id'],
      attrs['ref_object_type'],
      attrs['ref_object_id'],
      attrs['registry_reference_type_id']
    ]
  end

  # Checks whether a registry reference still matches the inherited attributes.
  #
  # @param reference [RegistryReference] existing reference
  # @param attributes [Hash{String => Object}] desired attributes
  # @return [Boolean] whether an attribute differs
  def reference_attributes_changed?(reference, attributes)
    attributes.any? { |attribute, value| reference[attribute] != value }
  end

  # Removes hierarchy links of places to countries they no longer belong to.
  #
  # @param existing_country_ids [Array<Integer>] previously linked country IDs
  # @param desired_country_entries [Hash{String => RegistryEntry}] desired countries
  # @param desired_place_entries [Hash{String => RegistryEntry}] desired places
  # @param country_by_place [Hash{String => String}] place QID => country QID
  # @return [void]
  def remove_outdated_parent_links(existing_country_ids, desired_country_entries, desired_place_entries, country_by_place)
    managed_country_ids = (existing_country_ids + desired_country_entries.values.map(&:id)).uniq
    return if managed_country_ids.empty?

    desired_place_entries.each do |place_qid, place_entry|
      country_entry = desired_country_entries[country_by_place[place_qid]]
      RegistryHierarchy
        .where(descendant_id: place_entry.id, ancestor_id: managed_country_ids)
        .where.not(ancestor_id: country_entry.id)
        .destroy_all
    end
  end

  # Destroys entries below places that no longer satisfy the criteria.
  #
  # @param existing_places [Array<RegistryEntry>] previously linked place entries
  # @param existing_countries [Array<RegistryEntry>] previously linked country entries
  # @param desired_place_ids [Array<Integer>] place IDs that must be kept
  # @param desired_country_ids [Array<Integer>] country IDs that must be kept
  # @param stats [Hash{Symbol => Integer}] counters updated in place
  # @return [void]
  def prune_stale_entries(existing_places, existing_countries, desired_place_ids, desired_country_ids, stats)
    existing_places.reject { |entry| desired_place_ids.include?(entry.id) }.each do |entry|
      entry.destroy!
      stats[:entries_removed] += 1
    end
    existing_countries.reject { |entry| desired_country_ids.include?(entry.id) }.each do |entry|
      entry.destroy!
      stats[:entries_removed] += 1
    end
  end

  # Maps registry entries to their Wikidata QID.
  #
  # @param entries [Array<RegistryEntry>] entries with preloaded norm_data
  # @return [Hash{String => RegistryEntry}] entries keyed by Wikidata QID
  def index_by_wikidata_nid(entries)
    provider_id = wikidata_provider.id
    entries.each_with_object({}) do |entry, index|
      datum = entry.norm_data.find do |norm_datum|
        norm_datum.norm_data_provider_id == provider_id && norm_datum.nid.present?
      end
      next unless datum
      index[datum.nid.to_s.strip] = entry
    end
  end

  # Creates an umbrella registry entry with its name and Wikidata norm datum.
  #
  # @param names [Hash{String => String}] locale => descriptor
  # @param name_type [RegistryNameType] name type for the primary registry name
  # @param wikidata_id [String] Wikidata QID
  # @param latitude [String, nil] latitude
  # @param longitude [String, nil] longitude
  # @return [RegistryEntry] created entry
  def create_entry(names:, name_type:, wikidata_id:, latitude: nil, longitude: nil)
    latitude = latitude.presence
    longitude = longitude.presence
    entry = RegistryEntry.create!(
      project_id: umbrella.id,
      workflow_state: 'public',
      list_priority: false,
      latitude: latitude,
      longitude: longitude,
      has_geo_coords: latitude.present? && longitude.present?
    )
    update_entry_names(entry, names, name_type)
    ensure_wikidata_norm_data(entry, wikidata_id)
    entry
  end

  # Updates coordinates and the geo flag of an existing entry when changed.
  #
  # @param entry [RegistryEntry] entry to update
  # @param latitude [String, nil] coordinate latitude
  # @param longitude [String, nil] coordinate longitude
  # @return [Boolean] whether attributes were changed
  def update_entry_attributes(entry, latitude, longitude)
    latitude = latitude.presence
    longitude = longitude.presence
    attributes = {}
    attributes[:latitude] = latitude if entry.latitude.to_s != latitude.to_s
    attributes[:longitude] = longitude if entry.longitude.to_s != longitude.to_s
    has_geo_coords = latitude.present? && longitude.present?
    attributes[:has_geo_coords] = has_geo_coords if entry.has_geo_coords != has_geo_coords
    return false if attributes.empty?
    entry.update!(attributes)
    true
  end

  # Updates the primary registry name translations of an entry.
  #
  # @param entry [RegistryEntry] entry whose name is updated
  # @param names [Hash{String => String}] locale => descriptor
  # @param name_type [RegistryNameType] name type used when no name exists yet
  # @return [Boolean] whether any translation changed
  def update_entry_names(entry, names, name_type)
    registry_name = primary_registry_name(entry, name_type)
    changed = false
    names.each do |locale, descriptor|
      next if descriptor.blank?
      next if registry_name.descriptor_without_fallback(locale) == descriptor
      registry_name.update(descriptor: descriptor, locale: locale)
      changed = true
    end
    changed
  end

  # Finds or creates the primary registry name for an entry.
  #
  # @param entry [RegistryEntry] registry entry
  # @param name_type [RegistryNameType] fallback name type for new names
  # @return [RegistryName] primary registry name
  def primary_registry_name(entry, name_type)
    name = entry.registry_names
                .joins(:registry_name_type)
                .where(registry_name_types: { code: 'spelling' })
                .order(:name_position)
                .first ||
           entry.registry_names.order(:name_position).first
    return name if name
    RegistryName.create!(
      registry_entry_id: entry.id,
      registry_name_type_id: name_type.id,
      name_position: 0
    )
  end

  # Stores the Wikidata QID as norm datum of an entry.
  #
  # @param entry [RegistryEntry] registry entry
  # @param wikidata_id [String] Wikidata QID
  # @return [void]
  def ensure_wikidata_norm_data(entry, wikidata_id)
    datum = entry.norm_data.find_or_initialize_by(norm_data_provider_id: wikidata_provider.id)
    return if datum.persisted? && datum.nid == wikidata_id
    datum.nid = wikidata_id
    datum.save!
  end

  # Creates the hierarchy link between parent and child if missing.
  #
  # @param parent [RegistryEntry] ancestor entry
  # @param child [RegistryEntry] descendant entry
  # @return [RegistryHierarchy, nil] existing or created link, nil for self references
  def ensure_hierarchy(parent, child)
    return nil if parent.id == child.id
    RegistryHierarchy.find_or_create_by!(ancestor_id: parent.id, descendant_id: child.id)
  end

  # Builds localized names from Wikidata labels with archive name fallbacks.
  #
  # @param entity [Hash, nil] Wikidata entity
  # @param languages [Array<String>] available project locales
  # @param fallback_entries [Array<RegistryEntry>] archive entries providing fallback names
  # @param fallback_label [String, nil] label used if no names exist at all
  # @return [Hash{String => String}] locale => descriptor
  def names_for_entity(entity, languages, fallback_entries: [], fallback_label: nil)
    names = {}
    labels = entity.is_a?(Hash) ? (entity['labels'] || {}) : {}
    languages.each do |locale|
      label = labels[locale]
      label = label['value'] if label.is_a?(Hash)
      names[locale] = label if label.present?
    end

    fallback_entries.each do |entry|
      entry.registry_names.each do |registry_name|
        registry_name.translations.each do |translation|
          locale = translation.locale.to_s
          next unless languages.include?(locale)
          next if names[locale].present?
          next if translation.descriptor.blank?
          names[locale] = translation.descriptor
        end
      end
    end

    preferred_locale = default_language(languages)
    if names.empty? && fallback_label.present?
      names[preferred_locale] = fallback_label
    elsif names.any? && !names.key?(preferred_locale)
      names[preferred_locale] = names.values.first
    end
    names
  end

  # Determines coordinates from archive entries or the Wikidata P625 claim.
  #
  # @param entries [Array<RegistryEntry>] archive entries with coordinates
  # @param entity [Hash, nil] Wikidata entity
  # @return [Array(String, String), Array(nil, nil)] latitude and longitude
  def coordinates_for(entries, entity)
    entries.each do |entry|
      next if entry.latitude.blank? || entry.longitude.blank?
      return [entry.latitude.to_s.strip, entry.longitude.to_s.strip]
    end
    wikidata_coordinates(entity) || [nil, nil]
  end

  # Extracts coordinates from a Wikidata P625 claim.
  #
  # @param entity [Hash, nil] Wikidata entity
  # @return [Array(String, String), nil] latitude and longitude
  def wikidata_coordinates(entity)
    statements = entity.is_a?(Hash) ? entity.dig('claims', COORDINATE_CLAIM) : nil
    return nil unless statements.is_a?(Array)

    statements.each do |statement|
      next if statement['rank'] == 'deprecated'
      snak = statement['mainsnak']
      next unless snak && snak['snaktype'] == 'value'
      value = snak.dig('datavalue', 'value')
      next unless value.is_a?(Hash) && value['latitude'].present? && value['longitude'].present?
      return [value['latitude'].to_s, value['longitude'].to_s]
    end
    nil
  end

  # Extracts Wikidata entity IDs from a claim property.
  #
  # @param entity [Hash, nil] Wikidata entity
  # @param property [String] Wikidata property ID
  # @return [Array<String>] entity QIDs in claim order
  def claim_entity_ids(entity, property)
    statements = entity.is_a?(Hash) ? entity.dig('claims', property) : nil
    return [] unless statements.is_a?(Array)

    ordered_statements = statements
      .reject { |statement| statement['rank'] == 'deprecated' }
      .sort_by { |statement| statement['rank'] == 'preferred' ? 0 : 1 }
    ordered_statements.filter_map do |statement|
      snak = statement['mainsnak']
      next unless snak && snak['snaktype'] == 'value'
      value = snak.dig('datavalue', 'value')
      value['id'] if value.is_a?(Hash)
    end.uniq
  end

  # Provides the fallback translations for the places entry in all locales.
  #
  # @param languages [Array<String>] available project locales
  # @return [Hash{String => String}] locale => descriptor
  def places_translations_for(languages)
    languages.each_with_object({}) do |locale, result|
      result[locale] = if TranslationValue.available?(PLACES_CODE, locale)
                         TranslationValue.for(PLACES_CODE, locale)
                       else
                         DEFAULT_PLACES_TRANSLATIONS[locale] ||
                           TranslationValue.for(PLACES_CODE, locale, {}, true)
                       end
    end
  end

  # @return [Array<String>] locales configured for the umbrella project
  def available_locales
    locales = Array(umbrella.available_locales).map(&:to_s).reject(&:blank?)
    locales = I18n.available_locales.map(&:to_s) if locales.empty?
    locales << umbrella.default_locale.to_s if umbrella.default_locale.present?
    locales.uniq
  end

  # @param languages [Array<String>] available project locales
  # @return [String] project default locale or the first available locale
  def default_language(languages)
    default = umbrella.default_locale.to_s
    languages.include?(default) ? default : languages.first
  end

  # @return [RegistryNameType] spelling name type of the umbrella project
  def umbrella_name_type
    @umbrella_name_type ||= umbrella.registry_name_types.find_by(code: 'spelling') ||
      umbrella.registry_name_types.order(:id).first ||
      umbrella.registry_name_types.create!(code: 'spelling', name: 'Bezeichner', order_priority: 3)
  end

  # @return [NormDataProvider] Wikidata norm data provider
  # @raise [RuntimeError] if no Wikidata provider exists
  def wikidata_provider
    @wikidata_provider ||= begin
      provider = NormDataProvider.where('LOWER(name) = ?', WIKIDATA_PROVIDER).first
      raise 'Wikidata norm data provider is missing' unless provider
      provider
    end
  end
end
