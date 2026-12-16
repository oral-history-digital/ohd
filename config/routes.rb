Rails.application.routes.draw do
  namespace :api, defaults: { format: :json } do
    namespace :v2 do
      resources :projects, only: [:index, :show]
    end
  end

  use_doorkeeper_openid_connect

  use_doorkeeper do
    controllers applications: 'oauth/applications'
  end

  get "up" => "rails/health#show", as: :rails_health_check

  scope "/:locale", :constraints => { locale: LOCALE_ROUTE_CONSTRAINT } do
    devise_for :users,
      controllers: {
        sessions: "sessions",
        confirmations: "confirmations",
        passwords: "passwords",
        registrations: "registrations"
      }
    resources :passkeys, only: [:index, :new, :create, :destroy]
    get "norm_data_api" => "registry_entries#norm_data_api"
    get 'catalog',                  to: 'catalog#index'
    get 'catalog/stats',            to: 'catalog#stats'
    get 'catalog/institutions',     to: 'catalog#index'
    get 'catalog/institutions/:id', to: 'catalog#institution'
    get 'catalog/archives/:id',     to: 'catalog#archive'
    get 'catalog/collections/:id',  to: 'catalog#collection'
  end

  concern :archive do
    get "register", to: "projects#show"
    get "norm_data_api" => "registry_entries#norm_data_api"
    get "random_featured_interviews", to: "interviews#random_featured"
    get "restricted_interviews", to: "interviews#restricted"
    resources :texts
    %w(conditions ohd_conditions privacy_protection contact legal_info accessibility).each do |page|
      get page, to: "texts#show"
    end

    get "project/edit-info", to: "projects#edit_info"
    get "project/edit-config", to: "projects#edit_config"
    get "project/edit-access-config", to: "projects#edit_access_config"
    get "project/edit-display", to: "projects#edit_display"
    get "admin/instance", to: "projects#show"
    get "admin/statistics", to: "projects#show"
    get "project/cmdi_metadata", to: "projects#cmdi_metadata"
    get "project/archiving_batches", to: "projects#archiving_batches_index"
    get "project/archiving_batches/:number", to: "projects#archiving_batches_show"
    resources :access_configs

    get 'metadata-import-template', to: "uploads#metadata_import_template"
    get 'edit-table-import-template', to: "edit_tables#import_template"

    resources :edit_tables, only: [:create, :show] do
      post :validate, on: :collection
      post :speakers, on: :collection
    end
    resources :languages
    resources :translation_values, except: [:show, :new, :edit]
    get "translations/:id", to: "translation_values#show"
    get "translation_strings", to: "translation_values#translations_by_locale"
    resources :metadata_fields#, only: [:create, :update, :index]
    resources :external_links#, only: [:create, :update, :index]
    resources :affiliates, only: [:create, :update, :destroy]
    resources :cooperation_partners, only: [:create, :update, :destroy]
    resources :leaders, only: [:create, :update, :destroy]
    resources :managers, only: [:create, :update, :destroy]
    resources :funders#, only: [:create, :update, :destroy]
    resources :institution_projects
    resources :comments

    resources :contributions, only: [:create, :update, :destroy]
    resources :biographical_entries, only: [:create, :show, :update]
    resources :photos, only: [:create, :update, :destroy]
    resources :materials, only: [:create, :update, :destroy]
    resources :logos, only: [:create, :update, :destroy]
    resources :sponsor_logos, only: [:create, :update, :destroy]
    get "media_streams/:archive_id/:tape/:resolution", to: "media_streams#show"
    resources :media_streams, only: [:create, :update, :destroy]
    resources :segments, only: [:create, :update, :index, :destroy, :show]
    resources :registry_entries, only: [:create, :show, :update, :index, :destroy]
    resources :registry_hierarchies, only: [:create, :destroy]
    resources :registry_names, only: [:create, :update, :destroy]
    resources :registry_references, only: [:create, :update, :destroy, :index]
    get "registry_references/for_reg_entry/:id", to: "registry_references#for_reg_entry"
    resources :registry_reference_types, only: [:create, :update, :index, :destroy]
    get "registry_reference_types/global", to: "registry_reference_types#global"
    resources :registry_name_types, only: [:create, :update, :index, :destroy]
    resources :norm_data
    resources :contribution_types, only: [:create, :update, :index, :destroy]
    resources :event_types
    resources :events
    resources :help_texts, only: [:index]
    resources :annotations, only: [:create, :update, :destroy]
    get "locations", to: "registry_references#locations"
    get "location_references", to: "registry_references#location_references"

    resources :people do
      resources :biographical_entries, only: [:destroy]
      resources :registry_references, only: [:create, :update, :destroy]
      resources :events, only: [:index, :show, :create, :update, :destroy]
      get 'landing_page_metadata'
      get 'contributions'
    end

    resources :collections do
      collection do
        get :countries
      end
      member do
        post :doi
      end
    end

    resources :transcripts, only: [:new, :create] do
      post :validate, on: :collection
      post :speakers, on: :collection
    end
    resources :uploads, only: [:new, :create] do
    end

    get "registry_entry_tree", to: "registry_entries#tree"
    get "global_registry_entry_tree", to: "registry_entries#global_tree"

    put "update_speakers/:id", to: "interviews#update_speakers"
    put "mark_texts/:id", to: "interviews#mark_texts"
    put "merge_registry_entries/:id", to: "registry_entries#merge"

    resources :interviews do
      member do
        #get :datacite
        get 'cmdi_metadata', action: :cmdi_metadata
        get :headings
        get :speaker_designations
        get :ref_tree
        get :reload_translations
        get :transcript
        get :observations
        get :export_photos
        get :export_materials
        get :download_datacite
        get :tei
        get :export_all
        Interview.non_public_method_names.each do |m|
          get m
        end
      end
      collection do
        post :dois
        get :export_metadata
        post :export_metadata
        post :reindex
      end
      resources :contributions, only: [:create, :destroy]
      resources :photos, only: [:create, :update, :destroy]
      resources :materials, only: [:create, :update, :destroy]
      resources :registry_references, only: [:create, :update, :destroy]
      resources :segments, only: [:create, :update, :index, :destroy]
      resources :transcripts, only: [:destroy]
      resources :tapes do
        collection do
          get :playlist
        end
        member do
          get :transcript
        end
      end
    end

    resources :user_roles, only: [:create, :destroy]
    resources :roles#, only: [:create, :update, :index]
    resources :role_permissions, only: [:create, :destroy]
    resources :permissions
    resources :interview_permissions, only: [:create, :destroy]


    resources :tasks
    resources :task_types#, only: [:create, :update, :index]
    resources :task_type_permissions, only: [:create, :destroy]

    namespace :admin do
      resources :users do
        collection do
          get :admin
        end
        member do
          post :flag
        end
      end
      resources :user_annotations do
        member do
          post :remove
          post :reject
          post :withdraw
          post :postpone
          post :accept
          post :review
        end
      end
      resources :user_statistics do
        collection do
          get :usage_report
        end
      end
      resources :interview_statistics, only: [:index]
      resources :imports do
        collection do
          get :for_interview
        end
      end
    end
  end

  concern :account do
    resources :users, only: [:update, :index] do
      member do
        get :confirm_new_email
        delete :cancel_email_change
      end
      collection do
        get :current
        get :check_email
        get :access_token
        get :newsletter_recipients
      end
    end
    resources :user_projects, only: [:create, :update]
    resources :user_contents do
      collection do
        get :segment_annotation
        post :create_annotation
        post :sort
      end
      member do
        patch :publish
        get :topics
        post :retract
        put :update_topics
        put :update_annotation
        get :publish_notice
      end
    end
  end

  concern :search do
    resources :searches, only: [:new] do
      collection do
        get :facets
        get :suggestions
        get :archive
        get :export_archive_search
        get :interview
        get :registry_entry
        get :map
        get 'map_references/:id', action: :map_references
        get :map_reference_types
      end
    end
  end

  # devise_for creates named routes
  # these named routes can NOT be reused in different scopes or constraints
  # but we need them in the routes version with and without :project_id
  #
  concern :unnamed_devise_routes do
    devise_scope :user do
      post "users", to: "registrations#create"
      post "users/sign_in", to: "sessions#create"
      get "users/sign_in", to: "sessions#new"
      get 'users/otp', to: 'sessions#otp'#, as: :users_otp
      post 'users/verify_otp', to: 'sessions#verify_otp'#, as: :users_verify_otp
      get 'users/resend_otp', to: 'sessions#resend_otp'#, as: :users_resend_otp
      post 'passkey_login/challenge', to: 'passkey_sessions#challenge'
      post 'passkey_login/verify', to:  'passkey_sessions#verify'

      get "users/is_logged_in", to: "sessions#is_logged_in"
      delete "users/sign_out", to: "sessions#destroy"
      patch "users/password", to: "passwords#update"
      get "users/password/edit", to: "passwords#edit"
      get "users/password/new", to: "passwords#new"
      put "users/password", to: "passwords#update"
      post "users/password", to: "passwords#create"
      get "users/confirmation", to: "confirmations#show"
      post "users/confirmation", to: "confirmations#create"
      put "user_projects/update", to: "user_projects#update"
    end
  end

  concern :basic_project_routes do
    resources :projects, only: [:show, :update, :destroy] do
      collection do
        get :list
      end
      member do
        get :collections, to: 'collections#for_project'
        get :contact_email
        put :favicon, action: :update_favicon
        delete :favicon, action: :remove_favicon
      end
    end
  end

  concern :all_project_routes do
    resources :projects, only: [:show, :index, :create, :update, :destroy] do
      collection do
        get :list
      end
      member do
        get :collections, to: 'collections#for_project'
        get :contact_email
        post :doi
        put :favicon, action: :update_favicon
        delete :favicon, action: :remove_favicon
      end
    end
  end

  # These are the routes for the OHD domain, including both:
  # 1) portal-level routes with /:locale (no :project_id)
  # 2) archive routes with /:project_id/:locale
  #
  # For development it is now set to portal.oral-history.localhost:3000
  # You should write portal.oral-history.localhost to your /etc/hosts file
  #
  # In production this should be the ohd-domain
  constraints(lambda { |request| OHD_DOMAIN == request.base_url }) do
    # Custom-domain visitors use this endpoint to check the portal session
    # before returning to their archive. It must accept every system locale,
    # including locales not served by portal pages below.
    scope "/:locale", :constraints => { locale: LOCALE_ROUTE_CONSTRAINT } do
      devise_scope :user do
        get "users/is_logged_in", to: "sessions#is_logged_in"
      end
    end

    # Main-level routes (no :project_id), e.g. homepage
    # The portal itself is only served in German and English,
    # but pages like /conditions, /privacy_protection, /contact, /legal_info are available in all locales.
    scope "/:locale", :constraints => { locale: LOCALE_ROUTE_CONSTRAINT } do
      get "", to: "projects#index"
      get "/", to: "projects#index"
      resource :homepage_settings, only: [:show, :update]
      namespace :admin do
        resource :instance_setting,
                 only: [:show, :update],
                 path: 'instance-settings',
                 controller: :homepage_settings do
          put 'breadcrumb-logo/:variant', action: :update_breadcrumb_logo
          delete 'breadcrumb-logo/:variant', action: :remove_breadcrumb_logo
        end
      end
      concerns :all_project_routes
      resources :institutions do
        collection do
          get :list
        end
      end
      resources :help_texts, only: [:index, :update]
      resources :logos, only: [:create, :update, :destroy]
      concerns :unnamed_devise_routes, :search, :archive
      concerns :account
    end

    # Project-level routes with :project_id
    scope "/:project_id", :constraints => { project_id: /[\-a-z0-9]{1,11}[a-z]/ } do
      get "/", to: redirect{|params, request|
        project = Project.by_identifier(params[:project_id])
        # Unknown shortname (e.g. a bot hitting /sitemap.xml or /testscript.php
        # that slips past the locale scope): return 404 instead of 500 on nil.
        raise ActionController::RoutingError, "No project: #{params[:project_id]}" if project.nil?
        "/#{project.identifier}/#{project.default_locale}"
      }
      scope "/:locale", :constraints => { locale: LOCALE_ROUTE_CONSTRAINT } do
        get "/", to: "projects#show"
        concerns :basic_project_routes
        resources :institutions do
          collection do
            get :list
          end
        end
        concerns :archive
        concerns :unnamed_devise_routes, :search
        concerns :account
      end
    end
  end

  # In development, set your project's archive_domain attribute to something you have
  # written into your /etc/hosts (localhost or www.example.com might just be there)
  #
  # In production, these are the routes for archiv.zwangsarbeit.de, archive.occupation-memories.org, etc.
  #
  constraints(lambda { |request| Project.archive_domains.include?(request.base_url) }) do
    get "/", to: redirect {|params, request| "/#{Project.by_domain(request.base_url).default_locale}"}
    # Same reasoning as for the portal domain above: only real locales may be
    # taken for the locale segment, junk like /lv.php has to 404 in the router.
    scope "/:locale", :constraints => { locale: LOCALE_ROUTE_CONSTRAINT } do
      get "", to: "projects#show"
      get "/", to: "projects#show"
      concerns :basic_project_routes
      resources :institutions do
        collection do
          get :list
        end
      end
      concerns :archive
      concerns :unnamed_devise_routes, :search
      concerns :account
    end
  end

  get "photos/src/:name" => "photos#src"
  get "photos/thumb/:name" => "photos#thumb"

  get "/de/hls.key" => "media_streams#hls"

  mount OaiRepository::Engine => "/de/oai_repository"
  root to: redirect("#{OHD_DOMAIN}/de")

end
