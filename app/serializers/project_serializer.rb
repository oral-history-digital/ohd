class ProjectSerializer < ApplicationSerializer
  attributes :id,
    :name,
    :display_name,
    :shortname,
    :display_shortname,
    :title,
    :num_interviews,
    :available_locales,
    :pseudo_available_locales,
    :default_locale,
    :view_modes,
    :pseudo_view_modes,
    :upload_types,
    :pseudo_upload_types,
    :fullname_on_landing_page,
    :has_map,
    :primary_color,
    :secondary_color,
    :editorial_color,
    :aspect_x,
    :aspect_y,
    :archive_id_number_length,
    :identifier,
    :is_catalog,
    :domain,
    :archive_domain,
    :domain_with_optional_identifier,
    :doi_status,
    :used_doi_prefix,
    :has_newsletter,
    :logged_out_visible_registry_entry_ids,
    :pseudo_logged_out_visible_registry_entry_ids,
    :hidden_registry_entry_ids,
    :pseudo_hidden_registry_entry_ids,
    :pdf_registry_entry_ids,
    :pseudo_pdf_registry_entry_ids,
    :hidden_transcript_registry_entry_ids,
    :pseudo_hidden_transcript_registry_entry_ids,
    :people,
    :collections,
    :collection_ids,
    :cooperation_partners,
    :leaders,
    :managers,
    :funders,
    :registry_name_types,
    :registry_reference_types,
    :registry_reference_type_ids,
    :task_types,
    :contribution_types,
    :metadata_fields,
    :external_links,
    :media_streams,
    :map_sections,
    :institution_projects,
    :logos,
    :sponsor_logos,
    :list_columns,
    :grid_fields,
    :root_registry_entry_id,
    :display_ohd_link,
    :show_preview_img,
    :show_legend,
    :show_references_wo_login_in_map_or_fulltext_search,
    :default_search_order,
    :workflow_state,
    :grant_project_access_instantly,
    :grant_access_without_login,
    :is_umbrella,
    :analytics_site_id,
    :favicon_url,
    :publication_date

  has_one :access_config
  has_many :texts

  def title
    object.shortname
  end

  def favicon_url
    return unless object.favicon.attached?

    Rails.application.routes.url_helpers.rails_blob_path(object.favicon, only_path: true)
  end

  def archive_domain
    object.archive_domain.blank? ? nil : object.archive_domain
  end

  # light-weight data.
  # can be loaded with the project for now.
  %w(
    registry_name_types
    registry_reference_types
    contribution_types
    metadata_fields
    external_links
    media_streams
    map_sections
    institution_projects
  ).each do |m|
    define_method m do
      object.send(m).inject({}) { |mem, c| mem[c.id] = "#{m.singularize.classify}Serializer".constantize.new(c); mem }
    end
  end

  def collections
    visible_collections.inject({}) { |mem, collection| mem[collection.id] = ::CollectionSerializer.new(collection); mem }
  end

  def collection_ids
    visible_collections.pluck(:id)
  end

  %w(
    cooperation_partners
    leaders
    managers
    funders
  ).each do |m|
    define_method m do
      object.send(m).inject({}) { |mem, c| mem[c.id] = AffiliateSerializer.new(c); mem }
    end
  end
  # more load-intense data.
  # should be loaded only where needed.
  %w(
    people
    task_types
    roles
  ).each do |m|
    define_method m do
      {}
    end
  end

  def logos
    object.logos.inject({}) { |mem, c| mem[c.id] = UploadedFileSerializer.new(c); mem }
  end

  def sponsor_logos
    object.sponsor_logos.inject({}) { |mem, c| mem[c.id] = UploadedFileSerializer.new(c); mem }
  end

  def display_name
    object.localized_hash(:display_name)
  end

  def name
    object.localized_hash(:name)
  end

  def root_registry_entry_id
    object.root_registry_entry.id
  end

  def is_umbrella
    object.umbrella?
  end

  def doi
    if Rails.env.test?
      '123'
    else
      Rails.configuration.datacite['prefix']
    end
  end

  private

  def visible_collections
    @visible_collections ||= if instance_options.key?(:visible_collection_ids)
      object.collections.where(id: instance_options[:visible_collection_ids])
    else
      CollectionPolicy::Scope.new(ProjectContext.new(nil, object), object.collections).resolve
    end
  end
end
