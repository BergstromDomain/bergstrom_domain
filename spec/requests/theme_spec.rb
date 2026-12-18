# spec/requests/theme_spec.rb
require "rails_helper"

# Each page's <body data-theme>: "professional" (dark) for Dossier, "personal"
# (light) for every other app and for the pages outside any app. The theme
# depends on the page, never on who is signed in.
RSpec.describe "Theme", type: :request do
  let(:uno)     { create(:user) }
  let(:charlie) { create(:user, :content_creator) }
  let(:adam)    { create(:user, :admin) }
  let(:sam)     { create(:user, :system_admin) }

  def theme
    response.body[/<body[^>]*data-theme="([^"]+)"/, 1]
  end

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Gives Dossier's landing page the Professional theme" do
      get dossier_path
      expect(theme).to eq("professional")
    end

    it "Gives a page inside Dossier the Professional theme" do
      sign_in_as(charlie)
      get dossier_engagements_path
      expect(response).to have_http_status(:ok)
      expect(theme).to eq("professional")
    end

    it "Gives Chronicle, Cookbook, Docket, Occasions and Snag the Personal theme" do
      [ chronicle_path, cookbook_path, docket_path, event_tracker_path, snag_path ].each do |path|
        get path
        expect(theme).to eq("personal"), "#{path} gave #{theme.inspect}"
      end
    end

    it "Gives a page inside Cookbook the Personal theme" do
      get browse_by_cuisine_recipes_path
      expect(response).to have_http_status(:ok)
      expect(theme).to eq("personal")
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Doesn't give Dossier's User Guide pages the Professional theme" do
      page = create(:guide_page, app_section: "dossier")
      sign_in_as(adam)
      get guide_page_path(page)
      expect(response).to have_http_status(:ok)
      expect(theme).to eq("personal")
    end
  end

  # 3) Alternative Paths ──────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Gives the same page the same theme whoever is signed in" do
      get dossier_path
      expect(theme).to eq("professional")

      [ uno, adam ].each do |user|
        sign_in_as(user)
        get dossier_path
        expect(theme).to eq("professional")
      end
    end

    it "Gives Dossier's reference-data pages the Professional theme" do
      sign_in_as(adam)
      get dossier_industries_path
      expect(response).to have_http_status(:ok)
      expect(theme).to eq("professional")
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Gives the pages outside any app the Personal theme" do
      [ root_path, about_path, new_session_path, guide_pages_path ].each do |path|
        get path
        expect(theme).to eq("personal"), "#{path} gave #{theme.inspect}"
      end

      sign_in_as(uno)
      get settings_path
      expect(theme).to eq("personal")
    end

    it "Gives System Admin the Personal theme" do
      sign_in_as(sam)
      get system_admin_users_path
      expect(response).to have_http_status(:ok)
      expect(theme).to eq("personal")
    end
  end
end
