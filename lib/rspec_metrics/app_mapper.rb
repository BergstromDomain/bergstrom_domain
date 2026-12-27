# lib/rspec_metrics/app_mapper.rb
module RspecMetrics
  # Maps a spec file path to the stable internal app identifier (Main,
  # Event_Tracker, Blog_Posts, ...) used to tag pushed test-result metrics.
  # Display/brand names (Occasions, Chronicle) are applied later, at the
  # Grafana panel level, not here — see Feature_-_Test_Result_Dashboard.md
  # decision #5 for why.
  class AppMapper
    UnmappedSpecError = Class.new(StandardError)

    # Exact-path overrides checked before the topic-based lookup below.
    OVERRIDES = {
      "spec/features/settings/chronicle_settings_spec.rb" => "Blog_Posts",
      "spec/features/settings/occasions_settings_spec.rb" => "Event_Tracker"
    }.freeze

    TOPICS_BY_APP = {
      "Event_Tracker" => %w[
        events event_types export import people social_media_platforms
        event_mute event_person event event_type_mute event_type person_mute
        person_social_media_account person social_media_platform
        events_mutes event_types_mutes people_mutes export_service import_service
        people_events person_event_filter person_contact
      ],
      # Cookbook's reference data. Dossier's languages are under spec/*/dossier/, so they map by prefix;
      # a language spec for another app would need its own entry or override.
      "Recipes" => %w[
        recipes cuisines food_types languages cuisine food_type language ingredient ingredient_section
      ],
      "Blog_Posts" => %w[
        blog_categories blog_posts blog_category blog_post_author blog_post
        comment like blog_post_export_service blog_post_filter jql
        purge_deleted_blog_posts_job
      ],
      "Main" => %w[
        auth contacts layouts pages settings shared system_admin
        app_permission contact policy user_app_setting user concerns
        footer build_info_service rspec_metrics toast_helper footer_helper
        guide_pages guide_page guide_images guide_page_loader guide_page_retirer guide_pages_visibility
        registrations sessions session passwords authentication email_verifications user_email_verification user_mailer mail_delivery_job
        left_nav left_navs application_helper_left_nav theme theme_helper tab_icon health_check
        eager_loading bullet_report bullet_suite_guard database_isolation
        app_catalog app_catalog_upcoming app_catalog_thumbnails browse_tree
        zip_bundling_service pdf_rendering_service docx_builder reference_data_loader required_credentials
        seeds case_insensitive_unique_indexes case_insensitive_index_migration reference_data_races single_database production_mail eager_load dockerfile
        dependabot ci_workflow application_cable theme_tokens tab_icon_files data_table_styles
        action_group_styles tasks reference_rake rspec_metrics_rake turbo_confirm_guard test_results_dashboard
      ]
    }.freeze

    # A topic or file name that is one of these words, its plural, or starts with it followed by "_"
    # belongs to that app, so a new spec for it needs no entry above (spec/models/dossier/…,
    # snag_comments_spec.rb, the landing pages chronicle_spec.rb and cookbook_spec.rb). Not a plain
    # prefix: "recipient" or "snagging" would be someone else's.
    PREFIXES = {
      "dossier" => "Dossier", "purge_deleted_dossier" => "Dossier",
      "recipe" => "Recipes", "purge_deleted_recipes" => "Recipes", "cookbook" => "Recipes",
      "blog_post" => "Blog_Posts", "chronicle" => "Blog_Posts",
      "event_tracker" => "Event_Tracker", "occasions" => "Event_Tracker",
      "snag" => "Snag", "docket" => "Docket"
    }.freeze

    TOPIC_TO_APP = TOPICS_BY_APP.each_with_object({}) do |(app, topics), lookup|
      topics.each { |topic| lookup[topic] = app }
    end.freeze

    SPEC_TYPE_BY_DIR = {
      "features" => "Feature",
      "models" => "Model",
      "requests" => "Request",
      "services" => "Service",
      "views" => "View",
      "lib" => "Lib",
      "helpers" => "Helper",
      "jobs" => "Job",
      "mailers" => "Mailer",
      "channels" => "Channel",
      "db" => "Database",
      "config" => "Config",
      "assets" => "Asset"
    }.freeze

    def self.app_for(spec_file_path)
      new(spec_file_path).app
    end

    def self.spec_type_for(spec_file_path)
      new(spec_file_path).spec_type
    end

    def initialize(spec_file_path)
      @path = spec_file_path.to_s.sub(%r{\A\./}, "")
    end

    def app
      OVERRIDES[@path] || by_prefix(file_stem) || TOPIC_TO_APP[topic] || by_prefix(topic) ||
        raise(UnmappedSpecError, "No app mapping for #{@path.inspect}")
    end

    def spec_type
      SPEC_TYPE_BY_DIR[spec_type_dir] || raise(UnmappedSpecError, "No spec_type mapping for #{@path.inspect}")
    end

    private

    def by_prefix(name)
      PREFIXES.find { |prefix, _app| name.to_s.match?(/\A#{prefix}(s?\z|s?_)/) }&.last
    end

    def file_stem
      File.basename(@path).sub(/_spec\.rb\z/, "")
    end

    def spec_type_dir
      @path.split("/")[1]
    end

    def topic
      remainder = @path.split("/")[2..] || []

      if remainder.size >= 2
        remainder.first
      else
        remainder.first.to_s.sub(/_spec\.rb\z/, "")
      end
    end
  end
end
