# spec/models/user_app_setting_spec.rb
require "rails_helper"

RSpec.describe UserAppSetting, type: :model do
  subject { build(:user_app_setting) }

  # ── Database Columns ──────────────────────────────────────────────────────
  describe "Database Columns" do
    it { is_expected.to have_db_column(:user_id).of_type(:integer).with_options(null: false) }
    it { is_expected.to have_db_column(:app_name).of_type(:string).with_options(null: false) }
    it { is_expected.to have_db_column(:start_page).of_type(:string) }
    it { is_expected.to have_db_column(:default_classification).of_type(:string).with_options(null: false, default: "restricted") }
    it { is_expected.to have_db_column(:default_language_id).of_type(:integer) }
    it { is_expected.to have_db_column(:timeline_professional).of_type(:boolean).with_options(null: false, default: true) }
    it { is_expected.to have_db_column(:timeline_personal).of_type(:boolean).with_options(null: false, default: true) }
    it { is_expected.to have_db_column(:timeline_hide_gaps).of_type(:boolean).with_options(null: false, default: false) }
  end

  # ── Associations ──────────────────────────────────────────────────────────
  describe "Associations" do
    it "belongs to a user" do
      setting = build(:user_app_setting)
      expect(setting.user).to be_a(User)
    end
  end

  describe "Default Language" do
    it { is_expected.to belong_to(:default_language).class_name("Language").optional }

    # 1) Happy Path ──────────────────────────────────────────────────────────
    it "uses the saved default Language" do
      swedish = create(:language, name: "Swedish", code: "sv")
      create(:language, name: "English", code: "en")
      subject.default_language = swedish
      expect(subject.effective_default_language).to eq(swedish)
    end

    # 2) Negative Path ───────────────────────────────────────────────────────
    it "returns nil when nothing is saved and there is no English Language" do
      expect(subject.effective_default_language).to be_nil
    end

    # 3) Alternative Paths ───────────────────────────────────────────────────
    it "falls back to English when nothing is saved" do
      english = create(:language, name: "English", code: "en")
      expect(subject.effective_default_language).to eq(english)
    end

    # 4) Edge Cases ──────────────────────────────────────────────────────────
    it "clears the saved default when that Language is deleted" do
      swedish = create(:language, name: "Swedish", code: "sv")
      setting = create(:user_app_setting, app_name: "recipes", default_language: swedish)
      swedish.destroy!
      expect(setting.reload.default_language_id).to be_nil
    end
  end

  describe "Timeline kinds (Dossier)" do
    # 1) Happy Path ──────────────────────────────────────────────────────────
    it "shows both Professional and Personal by default" do
      expect(subject.timeline_kinds).to eq(%w[professional personal])
    end

    # 2) Negative Path ───────────────────────────────────────────────────────
    it "drops unknown kinds" do
      subject.timeline_kinds = %w[personal bogus]
      expect(subject.timeline_kinds).to eq(%w[personal])
    end

    # 3) Alternative Paths ───────────────────────────────────────────────────
    it "saves Professional only" do
      setting = create(:user_app_setting, app_name: "dossier")
      setting.update!(timeline_kinds: %w[professional])
      expect(setting.reload.timeline_kinds).to eq(%w[professional])
    end

    # 4) Edge Cases ──────────────────────────────────────────────────────────
    it "accepts nothing ticked, or a single kind given as a String" do
      subject.timeline_kinds = nil
      expect(subject.timeline_kinds).to eq([])
      subject.timeline_kinds = "personal"
      expect(subject.timeline_kinds).to eq(%w[personal])
    end
  end

  # ── Class methods ─────────────────────────────────────────────────────────
  describe ".display_name_for" do
    it "returns 'Occasions' for event_tracker" do
      expect(UserAppSetting.display_name_for("event_tracker")).to eq("Occasions")
    end

    it "returns 'Chronicle' for blog_posts" do
      expect(UserAppSetting.display_name_for("blog_posts")).to eq("Chronicle")
    end

    it "returns 'Cookbook' for recipes" do
      expect(UserAppSetting.display_name_for("recipes")).to eq("Cookbook")
    end

    it "returns 'Dossier' for dossier" do
      expect(UserAppSetting.display_name_for("dossier")).to eq("Dossier")
    end

    it "returns 'Docket' for docket" do
      expect(UserAppSetting.display_name_for("docket")).to eq("Docket")
    end

    it "returns 'Snag' for snag" do
      expect(UserAppSetting.display_name_for("snag")).to eq("Snag")
    end

    it "falls back to a humanized name for an app without a mapped display name" do
      expect(UserAppSetting.display_name_for("photo_albums")).to eq("Photo albums")
    end
  end

  describe ".live_apps_by_display_name" do
    it "returns [display name, app_name] pairs sorted alphabetically by display name" do
      expect(UserAppSetting.live_apps_by_display_name).to eq(
        [ [ "Chronicle", "blog_posts" ], [ "Cookbook", "recipes" ], [ "Occasions", "event_tracker" ] ]
      )
    end

    it "leaves out Dossier until it has a user setting of its own" do
      expect(UserAppSetting.live_apps_by_display_name.map(&:last)).not_to include("dossier")
    end

    it "leaves out Docket until it has a user setting of its own" do
      expect(UserAppSetting.live_apps_by_display_name.map(&:last)).not_to include("docket")
    end

    it "leaves out Snag until it has a user setting of its own" do
      expect(UserAppSetting.live_apps_by_display_name.map(&:last)).not_to include("snag")
    end
  end

  # ── Validations ───────────────────────────────────────────────────────────
  describe "Validations" do
    # 1) Happy Path ──────────────────────────────────────────────────────────
    describe "Happy Path" do
      it "is valid with valid attributes" do
        expect(subject).to be_valid
      end

      it "defaults default_classification to restricted" do
        expect(UserAppSetting.new.default_classification).to eq("restricted")
      end

      %w[event_tracker blog_posts recipes dossier docket snag photo_albums].each do |name|
        it "is valid with app_name '#{name}'" do
          subject.app_name = name
          expect(subject).to be_valid
        end
      end

      %w[restricted contacts unrestricted].each do |classification|
        it "is valid with default_classification '#{classification}'" do
          subject.default_classification = classification
          expect(subject).to be_valid
        end
      end

      it "is valid with a nil start_page" do
        subject.start_page = nil
        expect(subject).to be_valid
      end
    end

    # 2) Negative Path ─────────────────────────────────────────────────────
    describe "Negative Path" do
      it "is invalid without a user" do
        subject.user = nil
        expect(subject).not_to be_valid
      end

      it "is invalid without an app_name" do
        subject.app_name = nil
        expect(subject).not_to be_valid
        expect(subject.errors[:app_name]).to include("can't be blank")
      end

      it "is invalid with an app_name outside the enum" do
        subject.app_name = "not_a_real_app"
        expect(subject).not_to be_valid
        expect(subject.errors[:app_name]).to be_present
      end

      it "is invalid with a default_classification outside the enum" do
        subject.default_classification = "not_a_real_classification"
        expect(subject).not_to be_valid
        expect(subject.errors[:default_classification]).to be_present
      end
    end

    # 3) Alternative Paths ──────────────────────────────────────────────────
    describe "Alternative Paths" do
      it "is invalid with a duplicate app_name for the same user" do
        user = create(:user)
        create(:user_app_setting, user: user, app_name: "event_tracker")
        duplicate = build(:user_app_setting, user: user, app_name: "event_tracker")

        expect(duplicate).not_to be_valid
        expect(duplicate.errors[:app_name]).to include("has already been taken")
      end

      it "is valid with the same app_name for different users" do
        user_a = create(:user)
        user_b = create(:user)
        create(:user_app_setting, user: user_a, app_name: "event_tracker")
        setting_b = build(:user_app_setting, user: user_b, app_name: "event_tracker")

        expect(setting_b).to be_valid
      end
    end

    # 4) Edge Cases ─────────────────────────────────────────────────────────
    describe "Edge Cases" do
      it "is valid with the same user having settings for multiple different apps" do
        user = create(:user)
        create(:user_app_setting, user: user, app_name: "event_tracker")
        other_app = build(:user_app_setting, user: user, app_name: "blog_posts")

        expect(other_app).to be_valid
      end
    end
  end
end
