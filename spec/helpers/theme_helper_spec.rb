# spec/helpers/theme_helper_spec.rb
require "rails_helper"

RSpec.describe ThemeHelper, type: :helper do
  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Gives Dossier the Professional theme" do
      assign(:left_nav_section, :dossier)
      expect(helper.app_theme).to eq("professional")
    end

    it "Gives Chronicle, Cookbook and Occasions the Personal theme" do
      %i[blog_posts recipes event_tracker].each do |section|
        assign(:left_nav_section, section)
        expect(helper.app_theme).to eq("personal")
      end
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Gives the User Guide the Personal theme" do
      assign(:left_nav_section, :guide_pages)
      expect(helper.app_theme).to eq("personal")
    end
  end

  # 3) Alternative Paths ──────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Gives Settings the Personal theme" do
      assign(:left_nav_section, :settings)
      expect(helper.app_theme).to eq("personal")
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Falls back to Personal when the page has no left nav section" do
      expect(helper.app_theme).to eq("personal")
    end

    it "Falls back to Personal for a section it doesn't know" do
      assign(:left_nav_section, :photo_albums)
      expect(helper.app_theme).to eq("personal")
    end
  end
end
