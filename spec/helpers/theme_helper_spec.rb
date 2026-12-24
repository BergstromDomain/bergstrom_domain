# spec/helpers/theme_helper_spec.rb
require "rails_helper"

RSpec.describe ThemeHelper, type: :helper do
  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Gives every app the theme of its category" do
      AppCatalog.all.each do |app|
        assign(:left_nav_section, app.key)
        expect(helper.app_theme).to eq(app.category.to_s), "#{app.brand} should be #{app.category}"
      end
    end

    it "Gives Dossier the Professional theme" do
      assign(:left_nav_section, :dossier)
      expect(helper.app_theme).to eq("professional")
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Never gives a Personal app the Professional theme" do
      AppCatalog.personal.each do |app|
        assign(:left_nav_section, app.key)
        expect(helper.app_theme).not_to eq("professional"), app.brand
      end
    end
  end

  # 3) Alternative Paths ──────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Gives the User Guide, outside any app, the Personal theme" do
      assign(:left_nav_section, :guide_pages)
      expect(helper.app_theme).to eq("personal")
    end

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
