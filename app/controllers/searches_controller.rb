class SearchesController < ApplicationController
  skip_before_action :authenticate_user!
  skip_after_action :verify_authorized, except: :interview
  skip_after_action :verify_policy_scoped

  def facets
    search = Interview.archive_search(current_user, current_project, locale, params)
    facets = current_project ?
      current_project.updated_search_facets(search) :
      {}

    # Remove any subfacets for collections that the user does not have access to
    if (subfacets = facets.dig(:collection_id, :subfacets))
      visible_ids = policy_scope(Collection)
        .where(id: subfacets.keys)
        .pluck(:id)
        .to_h { |id| [id.to_s, true] }
      subfacets.delete_if { |id, _| !visible_ids.key?(id.to_s) }
    end

    respond_to do |format|
      format.json do
        render json: { facets: facets }
      end
    end
  end

  def registry_entry
    search = RegistryEntry.search do
      fulltext params[:fulltext].blank? ? "emptyFulltextShouldNotResultInAllRegistryEntriesThisIsAComment" : params[:fulltext]
      with(:project_id, current_project.id)
      #order_by(:names, :asc)
      paginate page: params[:page] || 1, per_page: 200
    end

    respond_to do |format|
      format.html do
        render :template => "/react/app"
      end
      format.json do
        render json: {
          project: current_project.shortname,
          result_pages_count: search.results.total_pages,
          results_count: search.total,
          registry_entries: search.results.map do |result|
            Rails.cache.fetch("#{current_project.shortname}-registry_entry-#{result.id}-#{result.updated_at}-#{params[:fulltext]}") do
              cache_single(result, serializer_name: 'RegistryEntryWithAssociations')
            end
          end,
          fulltext: params[:fulltext],
        }
      end
    end
  end

  def search(interview, model, order, field_name = 'text')
    search_term = params[:fulltext].blank? ? "emptyFulltextShouldNotResultInAllSegmentsThisIsAComment" : params[:fulltext]
    if model == Segment
      locales = interview.alpha3s
    else
      locales = current_project.available_locales
    end
    fields_to_search = locales.map { |locale| "#{field_name}_#{locale}".to_sym }

    model.search do
      fulltext search_term, fields: fields_to_search do
        locales.each do |locale|
          highlight :"#{field_name}_#{locale}"
        end
      end
      with(:archive_id, interview.archive_id)
      with(:workflow_state, (
        current_user && (
          current_user.admin? ||
          current_user.roles?(interview.project, 'General', 'edit') ||
          current_user.interview_permissions.pluck(:interview_id).include?(interview.id)
        )
      ) && model.respond_to?(:workflow_spec) ? model.workflow_spec.states.keys : "public")
      order_by(order, :asc)
      paginate page: params[:page] || 1, per_page: 2000
    end
  end

  def found_instances(interview, model, search, field_name = 'text')
    search.hits.filter_map do |hit|
      record = hit.instance
      next unless record
      next if model == Segment && (record.interview_id != interview.id ||
        (record.tape_number.blank? && record.tape.nil?))

      instance = cache_single(record, serializer_name: model == Segment ? "SegmentHit" : nil, cache_key_suffix: field_name)
      instance[:text] = highlighted_text(interview, hit, field_name)
      instance
    end
  end

  def interview
    models_and_order = [
      [Segment, :sort_key],
      [BiographicalEntry, :start_date],
      [Photo, :id],
      [RegistryEntry, "text_#{locale}".to_sym],
      [Annotation, :id],
    ]

    interview = Interview.find_by!(archive_id: params[:id])
    authorize interview, :search_fulltext?

    models_and_order.each do |model, order|
      instance_variable_set "@#{model.name.underscore}_search", search(interview, model, order)
    end
    @mainheading_search = search(interview, Segment, :sort_key, 'mainheading')
    @subheading_search = search(interview, Segment, :sort_key, 'subheading')
    @observations_search = search(interview, Interview, :archive_id, 'observations')

    respond_to do |format|
      format.html do
        render :template => "/interviews/show"
      end
      format.json do
        json = {
          fulltext: params[:fulltext],
          archiveId: params[:id],
        }

        models_and_order.each do |model, order|
          json["found_#{model.name.underscore.pluralize}"] = found_instances(interview, model, instance_variable_get("@#{model.name.underscore}_search"))
        end

        mainheadings = found_instances(interview, Segment, @mainheading_search, 'mainheading')
        subheadings = found_instances(interview, Segment, @subheading_search, 'subheading')

        all_headings = mainheadings.concat(subheadings)
        sorted_headings = all_headings.sort { |a, b| a[:sort_key] <=> b[:sort_key] }

        json['found_headings'] = sorted_headings
        json['found_observations'] = found_instances(interview, Interview, @observations_search, 'observations')

        render plain: json.to_json
      end
    end
  end

  def map
    respond_to do |format|
      format.html do
        render :template => "/react/app"
      end
      format.json do
        cache_key_date = [Interview.maximum(:updated_at), RegistryEntry.maximum(:updated_at), MetadataField.maximum(:updated_at)].max
        scope = map_scope

        # Full-text matches depend on individual grants absent from this shared key.
        json = Rails.cache.fetch "#{current_project.cache_key}-map-search-#{cache_key_params}-#{cache_key_date}-#{scope}", force: params[:fulltext].present? do
          search = Interview.archive_search(current_user, current_project, locale, params, 10_000)
          umbrella = current_project.umbrella?
          repository = RegistryEntryRepository.new(current_project.id,
            map_interviewee_ids(search), map_interview_ids(search), scope,
            registry_entry_ids: umbrella ? umbrella_places_registry_entry_ids : nil,
            all_reference_types: umbrella)
          registry_entries = repository.combined_entries_for_map()

          ActiveModelSerializers::SerializableResource.new(registry_entries,
            each_serializer: SlimRegistryEntryMapSerializer
          ).as_json
        end

        render json: json
      end
    end
  end

  def map_references
    respond_to do |format|
      format.json do
        signed_in = current_user.present?
        has_permission = current_user&.accessible_projects&.include?(current_project)
        scope = map_scope
        umbrella = current_project.umbrella?
        registry_entry_ids = umbrella ?
          umbrella_map_reference_entry_ids(params[:id]) :
          params[:id]

        search = Interview.archive_search(current_user, current_project, locale, params, 10_000)
        interview_ids = map_interview_ids(search)
        repository = RegistryReferenceRepository.new

        interview_refs = repository.map_interview_references_for(registry_entry_ids,
          map_interviewee_ids(search), interview_ids, scope,
          all_reference_types: umbrella)
        interview_refs_serialized = ActiveModelSerializers::SerializableResource.new(interview_refs,
          each_serializer: SlimInterviewRegistryReferenceSerializer,
          default_locale: current_project.default_locale,
          signed_in: signed_in,
          has_permission: has_permission)

        segment_refs = repository.map_segment_references_for(registry_entry_ids,
          interview_ids, scope)
        segment_refs_serialized = ActiveModelSerializers::SerializableResource.new(segment_refs,
          each_serializer: SlimSegmentRegistryReferenceSerializer,
          default_locale: current_project.default_locale,
          signed_in: signed_in,
          has_permission: has_permission)

        references = {
          interview_references: interview_refs_serialized,
          segment_references: segment_refs_serialized
        }

        render json: references
      end
    end
  end

  def map_reference_types
    respond_to do |format|
      format.json do
        if current_project.umbrella?
          render json: []
        else
          registry_reference_types = RegistryReferenceType.for_map(I18n.locale, current_project.id)

          render json: registry_reference_types, each_serializer: SlimRegistryReferenceTypeMapSerializer
        end
      end
    end
  end

  def archive
    respond_to do |format|
      format.html do
        render :template => "/react/app"
      end
      format.json do
        if ActiveModel::Type::Boolean.new.cast(params[:ids_only])
          # Use a very high limit to ensure we get all results, since pagination is disabled when ids_only is true
          search = Interview.archive_search(current_user, current_project, locale, params, 999_999)

          render json: {
            results_count: search.total,
            archive_ids: search.hits.map { |hit| hit.stored(:archive_id) }
          }

          next
        end

        search = Interview.archive_search(current_user, current_project, locale, params)
        public_description = current_project.umbrella? ? false : current_project.public_description?
        search_results_metadata_fields = current_project.search_results_metadata_fields

        render json: {
          result_pages_count: search.results.total_pages,
          results_count: search.total,
          interviews: search.results.map do |i|
            cache_single(
              i,
              serializer_name: current_user ? 'InterviewLoggedInSearchResult' : 'InterviewBase',
              public_description: public_description,
              search_results_metadata_fields: search_results_metadata_fields,
              project_available_locales: current_project.available_locales,
              project_shortname: current_project.shortname
            )
          end,
          page: params[:page].to_i || 1,
          fulltext: params[:fulltext]
        }
      end
      format.csv do
        search = Interview.archive_search(current_user, current_project, locale, params, 999999)
        desired_columns = current_project.list_columns.map(&:name)
        options = {col_sep: "\t", quote_char: "\x00"}
        csv = CSV.generate(options) do |csv|
          csv << (desired_columns.map { |c| t("search_facets.#{c}") }).insert(0, t("title"))
          interviews = search.results.map { |i| cache_single(i) }
          interviews.each do |interview|
            values = (desired_columns.map { |c| interview[c].class == Hash ? interview[c][locale.to_s] : interview[c] }).insert(0, interview["short_title"][locale.to_s])
            csv << values
          end
        end
        send_data csv
      end
    end
  end

  def suggestions
    respond_to do |format|
      format.json do
        dropdown_values = Interview.dropdown_search_values(current_project, current_user)
        cache_key_prefix = current_project.present? ? "project-#{current_project.id}" : 'global'
        render json: {
          all_interviews_titles: current_user ? dropdown_values[:all_interviews_titles] : [],
          all_interviews_pseudonyms: current_user ? dropdown_values[:all_interviews_pseudonyms] : [],
          sorted_archive_ids: Rails.cache.fetch("#{cache_key_prefix}-sorted_archive_ids-#{Interview.maximum(:created_at)}") { Interview.archive_ids_by_alphabetical_order(locale) },
        }
      end
    end
  end

  private

  def map_interviewee_ids(search)
    interviewee_ids = search.hits.map{|hit| hit.stored(:interviewee_id)}
    interviewee_ids
  end

  def map_interview_ids(search)
    interview_ids = search.hits.map { |hit| hit.primary_key.to_i }
    interview_ids
  end

  def map_scope
    show_all = ActiveModel::Type::Boolean.new.cast(params[:all])
    scope = show_all &&
            current_user &&
            (current_user.admin? || current_user.roles?(current_project, 'General', 'edit')) ?
            ['public', 'restricted', 'unshared'] : 'public'
  end

  # Returns the registry entry IDs used for umbrella map references.
  #
  # A requested entry inside the umbrella places subtree includes its own
  # descendants. Requests outside or without a matching subtree entry fall back
  # to the whole umbrella places subtree.
  #
  # @param requested_id [String, Integer, nil] requested map registry entry ID
  # @return [Array<Integer>] umbrella places subtree entry IDs
  def umbrella_map_reference_entry_ids(requested_id)
    places = RegistryEntry.umbrella_places
    return [] unless places
    subtree_ids = places.subtree_entry_ids
    entry_id = requested_id.to_i
    if entry_id.positive? && subtree_ids.include?(entry_id)
      entry = RegistryEntry.find_by(id: entry_id)
      return entry.subtree_entry_ids if entry
    end
    subtree_ids
  end

  # @return [Array<Integer>] all umbrella places subtree entry IDs
  def umbrella_places_registry_entry_ids
    @umbrella_places_registry_entry_ids ||= RegistryEntry.umbrella_places_subtree_entry_ids
  end

  def highlighted_text(interview, hit, field_name = 'text')
    (interview.alpha3s | I18n.available_locales).inject({}) do |mem, locale|
      mem[locale] = hit.highlights("#{field_name}_#{locale}").inject([]) do |m, highlight|
        highlighted = highlight.format { |word| "<mark>#{word}</mark>" }
        # Escape transcription characters, then unescape the <mark> tags again.
        escaped = ERB::Util.html_escape_once(highlighted).to_s
          .sub(/:/, "").strip()
          .gsub("&lt;mark&gt;", "<mark>")
          .gsub("&lt;/mark&gt;", "</mark>")
        m << escaped
      end.join(" ").gsub("&nbsp;", " ").strip
      mem
    end
  end

  def icon(code)
    @iconhash ||= {
      # interview_location: ["microphone", "#98d441"],
      camp: ["circle-o", "#8b0f09"], # Lager und Haftstätten
      companie: ["industry", "#19196e"], # Firmen und Einsatzstellen
      birth_location: ["asterisk", "#59b4db"], #Geburtsort
      deportation_location: ["arrow-left", "#006939"], # Deportationsorte
      return_location: ["home", "#006939"], # Wohnorte ab 1945
      # place_of_death: ["bullseye", "#59b4db"],
      # home_location: ["home", "#59b4db"],
    }
    @iconhash[code.to_sym]
  end

  def link_element(interview, rrt, locale)
    pathBase = params[:project_id] ? "#{params[:project_id]}/#{locale}" : locale
    "<a href='/#{pathBase}/interviews/#{interview.archive_id}'>#{rrt.to_s(locale)} - #{interview.short_title(locale)} (#{interview.archive_id})<br/><small>#{interview.language.name(locale)}</small></a>"
  end

end
