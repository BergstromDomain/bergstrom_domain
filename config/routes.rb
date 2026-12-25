# config/routes.rb
Rails.application.routes.draw do
  # The deploy proxy polls this before sending traffic to a new version (200 once the app boots).
  get "up" => "rails/health#show", as: :rails_health_check

  resource  :session, only: %i[new create destroy]
  resource  :left_nav, only: [] do
    patch :toggle_visibility
    patch :toggle_section
  end
  resources :passwords, param: :token, only: %i[new create edit update]
  get "verify_email/:token", to: "email_verifications#show", as: :verify_email
  resource :email_verification, only: %i[new create]
  mount LetterOpenerWeb::Engine, at: "/letter_opener" if Rails.env.development?
  resources :people do
    member do
      post   :mute
      delete :unmute
    end
  end
  resources :event_types do
    member do
      post   :mute
      delete :unmute
    end
  end
  resources :social_media_platforms

  # Calendar views — declared before resources :events
  get "events/by_day",   to: "events#by_day",   as: :events_by_day
  get "events/by_week",  to: "events#by_week",  as: :events_by_week
  get "events/by_month", to: "events#by_month", as: :events_by_month

  resources :events do
    member do
      post   :mute
      delete :unmute
    end
  end

  # Sign up
  get  "sign_up", to: "registrations#new",    as: :sign_up
  post "sign_up", to: "registrations#create"

  # Contacts Management — custom-named member routes to avoid colliding with
  # the existing singular contact_path (the static "Contact Me" page below)
  resources :contacts, only: %i[index create] do
    collection { get :search }
  end
  patch  "contacts/:id/confirm", to: "contacts#confirm", as: :confirm_contact
  delete "contacts/:id",         to: "contacts#destroy",  as: :remove_contact

  # Settings
  get    "settings",                     to: "settings#show",                as: :settings
  get    "settings/edit",                to: "settings#edit",                as: :edit_settings
  patch  "settings",                     to: "settings#update"
  patch  "settings/password",            to: "settings#update_password",     as: :settings_password
  delete "settings",                     to: "settings#destroy"
  post   "settings/resend_verification", to: "settings#resend_verification", as: :resend_verification
  get    "settings/preferences",         to: "settings#preferences",         as: :preferences_settings
  patch  "settings/preferences",         to: "settings#update_preferences"
  get    "settings/chronicle",           to: "settings#chronicle_settings",  as: :chronicle_settings
  patch  "settings/chronicle",           to: "settings#update_chronicle_settings"
  get    "settings/cookbook",            to: "settings#cookbook_settings",   as: :cookbook_settings
  patch  "settings/cookbook",            to: "settings#update_cookbook_settings"
  get    "settings/occasions",           to: "settings#occasions_settings",  as: :occasions_settings
  patch  "settings/occasions",           to: "settings#update_occasions_settings"

  get "user_guide", to: "pages#user_guide", as: :user_guide
  resources :guide_pages, path: "guide-pages"
  # Screenshots shown in guide pages, served from docs/user-guide/<app>/images/
  get "user-guide/images/:app/:name.png", to: "guide_images#show", as: :guide_image, format: false,
    constraints: { app: /[a-z0-9_-]+/, name: /[a-z0-9_-]+/ }

  # People & Events — Filter/Download/Import (Occasions' equivalent of
  # Chronicle's Filter/Download/Import Blog Posts trio)
  get "people-events/filter", to: "people_events#filter", as: :filter_people_events

  get "people-events/export",     to: "people_events_exports#index", as: :people_events_exports
  get "people-events/export/csv", to: "people_events_exports#csv",   as: :csv_people_events_exports

  get  "people-events/import",          to: "people_events_imports#new",      as: :new_people_events_import
  post "people-events/import",          to: "people_events_imports#create",   as: :people_events_imports
  get  "people-events/import/template", to: "people_events_imports#template", as: :template_people_events_imports

  # Stub pages
  get "event_tracker", to: "pages#event_tracker", as: :event_tracker
  get "chronicle",     to: "pages#chronicle",     as: :chronicle
  get "cookbook",      to: "pages#cookbook",      as: :cookbook
  get "dossier",       to: "pages#dossier",       as: :dossier
  get "docket",        to: "pages#docket",        as: :docket
  get "snag",          to: "pages#snag",          as: :snag
  scope "snag", as: "snag" do
    resources :snags, only: %i[index new create show edit update] do
      get :mine, on: :collection
      # Update/destroy are the shallow comments/:id routes declared under blog_posts.
      resources :comments, only: %i[create]
    end
  end
  # A snag's own page is snag_snag_path (the landing page has the name "snag"), so url_for(snag) and
  # redirect_to(snag), as CommentsController does for any commentable, go there.
  resolve("Snag") { |snag, options| route_for(:snag_snag, snag, options) }
  namespace :dossier do
    resource :profile, only: %i[show edit update]
    resources :cv_variants do
      member do
        get    :selection
        patch  :selection, action: :update_selection
        delete :selection, action: :reset_selection
        get    :pdf
        get    :docx
      end
    end
    resource :master_cv, only: :show do
      get :pdf
      get :docx
    end
    resource :import, only: %i[new create] do
      post :preview
    end
    get "timeline/:from/:to", to: "periods#show", as: :period,
                              constraints: { from: /\d{4}-\d{2}-\d{2}/, to: /\d{4}-\d{2}-\d{2}/ }
    get "my-technical-skills", to: "my_skills#index", as: :my_skills
    get "my-soft-skills", to: "soft_skills#index", as: :soft_skills
    # The old addresses, for bookmarks, keeping any query string.
    { "my-skills" => "my-technical-skills", "soft-skills" => "my-soft-skills" }.each do |old_path, new_path|
      get old_path, to: redirect { |_, request| "/dossier/#{new_path}#{"?#{request.query_string}" if request.query_string.present?}" }
    end
    get "experience", to: "experience#index", as: :experience
    resources :credentials do
      resources :files, only: :show, controller: "credential_files"
    end
    resources :contributions do
      get  :deleted, on: :collection
      post :restore, on: :member
      resources :files, only: :show, controller: "contribution_files"
    end
    get "courses/browse", to: "courses#browse", as: :browse_courses
    get "courses/filter", to: "courses#filter", as: :filter_courses
    resources :engagements do
      get  :deleted, on: :collection
      post :restore, on: :member
      resources :colleagues, except: %i[index show], controller: "engagement_colleagues"
    end
    resources :assignments, except: :index do
      get :deleted, on: :collection
      member do
        patch :move
        post  :restore
      end
      resources :colleagues, except: %i[index show]
      resources :partners, except: %i[index show], controller: "assignment_partners" do
        resources :staff_members, except: %i[index show], path: "staff"
      end
    end
    resources :achievements do
      get :deleted, on: :collection
      member do
        patch :move
        post  :restore
      end
    end
    resources :credential_types, :employment_types, :industries, :locations, :organisations, :roles, :skill_categories
    resources :skills do
      member do
        get  :merge
        post :merge, action: :perform_merge
      end
    end
  end

  # Chronicle export — declared before resources :blog_posts so these literal
  # paths win over the :id wildcard on GET /blog-posts/:id
  get "blog-posts/export",      to: "blog_exports#index", as: :blog_exports
  get "blog-posts/export/csv",  to: "blog_exports#csv",    as: :csv_blog_exports
  get "blog-posts/export/pdfs", to: "blog_exports#pdfs",   as: :pdfs_blog_exports
  get "blog-posts/export/full", to: "blog_exports#full",   as: :full_blog_exports

  get  "blog-posts/import",          to: "blog_imports#new",      as: :new_blog_import
  post "blog-posts/import",          to: "blog_imports#create",   as: :blog_imports
  get  "blog-posts/import/template", to: "blog_imports#template", as: :template_blog_imports

  # Chronicle (Blog Posts)
  resources :blog_posts, path: "blog-posts" do
    resource :like, only: %i[create destroy], controller: "likes"
    resources :comments, only: %i[create update destroy], shallow: true
    member do
      post :publish
      post :unpublish
      post :restore
      get  :pdf
    end
    collection do
      post :convert_format
      get  :deleted
      get  :filter
    end
  end
  resources :blog_categories, path: "blog-post-categories"

  # Declared before resources :recipes so "export" isn't read as a recipe slug.
  get "recipes/export",      to: "recipe_exports#index", as: :recipe_exports
  get "recipes/export/csv",  to: "recipe_exports#csv",   as: :csv_recipe_exports
  get "recipes/export/pdfs", to: "recipe_exports#pdfs",  as: :pdfs_recipe_exports

  resources :recipes, only: %i[new create show edit update destroy] do
    resource :like, only: %i[create destroy], controller: "likes"
    # Update/destroy are the shallow comments/:id routes declared under blog_posts.
    resources :comments, only: %i[create]
    member do
      get  :pdf
      post :publish
      post :unpublish
      post :restore
    end
    collection do
      get  :deleted
      get  :filter
      get  "browse/cuisine",   action: :browse_by_cuisine,   as: :browse_by_cuisine
      get  "browse/food-type", action: :browse_by_food_type, as: :browse_by_food_type
      get  "find-by-ingredients", action: :find_by_ingredients, as: :find_by_ingredients
      post :convert_format
    end
  end

  # Cookbook reference data
  resources :cuisines
  resources :food_types, path: "food-types"
  resources :languages

  root "pages#home"
  get "about",      to: "pages#about"
  get "contact",    to: "pages#contact"

  namespace :system_admin do
    resources :users, only: %i[index show] do
      member do
        post :approve
        post :suspend
        post :reactivate
        post :reject
        patch :role
      end
    end
  end
  # Failed and pending jobs for System Admins; the System Admin check is in its base controller
  # (config.mission_control.jobs.base_controller_class).
  mount MissionControl::Jobs::Engine, at: "/system_admin/jobs"
end
