# spec/lib/rspec_metrics/app_mapper_spec.rb
require "rails_helper"
require Rails.root.join("lib/rspec_metrics/app_mapper").to_s

RSpec.describe RspecMetrics::AppMapper do
  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    context "Event_Tracker" do
      it "Maps a spec/features subdirectory topic" do
        expect(described_class.app_for("spec/features/events/events_by_week_spec.rb")).to eq("Event_Tracker")
      end

      it "Maps a flat spec/models file topic" do
        expect(described_class.app_for("spec/models/person_spec.rb")).to eq("Event_Tracker")
      end

      it "Maps a flat spec/requests file topic" do
        expect(described_class.app_for("spec/requests/events_mutes_spec.rb")).to eq("Event_Tracker")
      end

      it "Maps a flat spec/services file topic" do
        expect(described_class.app_for("spec/services/export_service_spec.rb")).to eq("Event_Tracker")
      end
    end

    context "Blog_Posts" do
      it "Maps a spec/features subdirectory topic" do
        expect(described_class.app_for("spec/features/blog_posts/create_blog_post_spec.rb")).to eq("Blog_Posts")
      end

      it "Maps a flat spec/models file topic" do
        expect(described_class.app_for("spec/models/comment_spec.rb")).to eq("Blog_Posts")
      end

      it "Maps the jql services subdirectory topic" do
        expect(described_class.app_for("spec/services/jql/evaluator_spec.rb")).to eq("Blog_Posts")
      end
    end

    context "Main" do
      it "Maps a spec/features subdirectory topic" do
        expect(described_class.app_for("spec/features/auth/sign_in_spec.rb")).to eq("Main")
      end

      it "Maps a flat spec/models file topic" do
        expect(described_class.app_for("spec/models/policy_spec.rb")).to eq("Main")
      end

      it "Maps the spec/models/concerns subdirectory topic" do
        expect(described_class.app_for("spec/models/concerns/roleable_spec.rb")).to eq("Main")
      end

      it "Maps the spec/requests/system_admin subdirectory topic" do
        expect(described_class.app_for("spec/requests/system_admin/users_spec.rb")).to eq("Main")
      end

      it "Maps a spec/views subdirectory topic" do
        expect(described_class.app_for("spec/views/shared/_toast.html.erb_spec.rb")).to eq("Main")
      end
    end

    context "Specs left unmapped before Snag #10" do
      it "Maps Cookbook's specs, its reference data included, to Recipes" do
        %w[spec/features/recipes/create_recipe_spec.rb spec/features/cuisines/list_cuisines_spec.rb
           spec/models/ingredient_section_spec.rb spec/services/recipe_filter_spec.rb
           spec/jobs/purge_deleted_recipes_job_spec.rb spec/db/cookbook_seeds_spec.rb].each do |path|
          expect(described_class.app_for(path)).to eq("Recipes"), path
        end
      end

      it "Maps every spec named for Dossier, Snag or Docket to that app" do
        expect(described_class.app_for("spec/models/dossier/skill_spec.rb")).to eq("Dossier")
        expect(described_class.app_for("spec/jobs/purge_deleted_dossier_assignments_job_spec.rb")).to eq("Dossier")
        expect(described_class.app_for("spec/requests/snag_comments_spec.rb")).to eq("Snag")
        expect(described_class.app_for("spec/lib/tasks/snag_rake_spec.rb")).to eq("Snag")
        expect(described_class.app_for("spec/features/docket/landing_spec.rb")).to eq("Docket")
      end

      it "Maps the User Guide and Chronicle's import and export services" do
        expect(described_class.app_for("spec/features/guide_pages/show_guide_page_spec.rb")).to eq("Main")
        expect(described_class.app_for("spec/services/blog_post_zip_import_service_spec.rb")).to eq("Blog_Posts")
      end
    end

    context "settings/ file-level overrides" do
      it "Maps chronicle_settings_spec.rb to Blog_Posts, not the Main directory default" do
        expect(described_class.app_for("spec/features/settings/chronicle_settings_spec.rb")).to eq("Blog_Posts")
      end

      it "Maps occasions_settings_spec.rb to Event_Tracker, not the Main directory default" do
        expect(described_class.app_for("spec/features/settings/occasions_settings_spec.rb")).to eq("Event_Tracker")
      end
    end

    context "spec_type_for the directories added for Snag #10" do
      it "Names each one" do
        { "spec/mailers/user_mailer_spec.rb" => "Mailer", "spec/channels/application_cable/connection_spec.rb" => "Channel",
          "spec/db/seeds_spec.rb" => "Database", "spec/config/dockerfile_spec.rb" => "Config",
          "spec/assets/theme_tokens_spec.rb" => "Asset" }.each do |path, type|
          expect(described_class.spec_type_for(path)).to eq(type), path
        end
      end
    end

    context "spec_type_for" do
      it "Maps each spec-type directory to its singular Title Case name" do
        expect(described_class.spec_type_for("spec/features/events/events_by_week_spec.rb")).to eq("Feature")
        expect(described_class.spec_type_for("spec/models/person_spec.rb")).to eq("Model")
        expect(described_class.spec_type_for("spec/requests/contacts_spec.rb")).to eq("Request")
        expect(described_class.spec_type_for("spec/services/export_service_spec.rb")).to eq("Service")
        expect(described_class.spec_type_for("spec/views/shared/_toast.html.erb_spec.rb")).to eq("View")
        expect(described_class.spec_type_for("spec/lib/rspec_metrics/app_mapper_spec.rb")).to eq("Lib")
        expect(described_class.spec_type_for("spec/helpers/toast_helper_spec.rb")).to eq("Helper")
        expect(described_class.spec_type_for("spec/jobs/purge_deleted_blog_posts_job_spec.rb")).to eq("Job")
      end
    end

    context "spec/lib (dogfooding: this metrics pipeline's own specs)" do
      it "Maps spec/lib/rspec_metrics to Main" do
        expect(described_class.app_for("spec/lib/rspec_metrics/formatter_spec.rb")).to eq("Main")
      end
    end

    context "spec/helpers and spec/jobs" do
      it "Maps toast_helper and footer_helper to Main" do
        expect(described_class.app_for("spec/helpers/toast_helper_spec.rb")).to eq("Main")
        expect(described_class.app_for("spec/helpers/footer_helper_spec.rb")).to eq("Main")
      end

      it "Maps purge_deleted_blog_posts_job to Blog_Posts" do
        expect(described_class.app_for("spec/jobs/purge_deleted_blog_posts_job_spec.rb")).to eq("Blog_Posts")
      end
    end
  end

  # 2) Negative Path ────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Raises a clear error for a path with no known topic mapping" do
      expect { described_class.app_for("spec/models/some_future_model_spec.rb") }
        .to raise_error(RspecMetrics::AppMapper::UnmappedSpecError, /some_future_model/)
    end

    it "Raises a clear error for spec_type_for given an unrecognised spec-type directory" do
      expect { described_class.spec_type_for("spec/widgets/some_widget_spec.rb") }
        .to raise_error(RspecMetrics::AppMapper::UnmappedSpecError, /widgets/)
    end
  end

  # 3) Alternative Paths ───────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Gives every app's landing page spec in pages/ to that app, not Main" do
      { "chronicle" => "Blog_Posts", "cookbook" => "Recipes", "docket" => "Docket", "dossier" => "Dossier",
        "event_tracker" => "Event_Tracker", "snag" => "Snag" }.each do |page, app|
        expect(described_class.app_for("spec/features/pages/#{page}_spec.rb")).to eq(app), page
      end
      expect(described_class.app_for("spec/features/pages/home_spec.rb")).to eq("Main")
    end

    it "Matches an app's word, not any name that merely starts with it" do
      expect { described_class.app_for("spec/models/recipient_spec.rb") }.to raise_error(RspecMetrics::AppMapper::UnmappedSpecError)
      expect { described_class.app_for("spec/models/snagging_spec.rb") }.to raise_error(RspecMetrics::AppMapper::UnmappedSpecError)
      expect(described_class.app_for("spec/requests/snags_spec.rb")).to eq("Snag")
      expect(described_class.app_for("spec/helpers/blog_posts_helper_spec.rb")).to eq("Blog_Posts")
    end

    it "Accepts a path with a leading './' as RSpec's own file_path values have" do
      expect(described_class.app_for("./spec/models/person_spec.rb")).to eq("Event_Tracker")
    end

    it "Accepts a Pathname as well as a String" do
      expect(described_class.app_for(Pathname.new("spec/models/person_spec.rb"))).to eq("Event_Tracker")
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Falls back to the settings/ directory default (Main) for a file with no explicit override" do
      expect(described_class.app_for("spec/features/settings/preferences_spec.rb")).to eq("Main")
    end

    it "Maps every spec file in the repo to an app and a spec type, so none is left off the dashboard (Snag #10)" do
      files = IO.popen([ "git", "-C", Rails.root.to_s, "ls-files", "spec/*_spec.rb" ], &:read).split("\n")
      expect(files.size).to be > 100
      unmapped = files.reject do |file|
        described_class.app_for(file) && described_class.spec_type_for(file)
      rescue RspecMetrics::AppMapper::UnmappedSpecError
        false
      end
      expect(unmapped).to be_empty, "add to AppMapper: #{unmapped.first(10).join(', ')}"
    end

    it "Correctly derives the topic from an .html.erb_spec.rb view spec filename" do
      expect(described_class.app_for("spec/views/layouts/_footer.html.erb_spec.rb")).to eq("Main")
    end
  end
end
