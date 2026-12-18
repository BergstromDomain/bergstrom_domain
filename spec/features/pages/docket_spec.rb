# spec/features/pages/docket_spec.rb
require "rails_helper"

RSpec.describe "Docket", type: :feature do
  let(:uno)     { create(:user) }
  let(:charlie) { create(:user, :content_creator) }

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    before { visit docket_path }

    it "Shows the Docket heading and its tag line as the subtitle" do
      expect(page).to have_selector("h1.page-title", text: "Docket")
      expect(page).to have_selector(".page-header__subtitle", text: "Make to-do lists, share them, and see what's due.")
    end

    it "Renders via the shared app landing template with the Docket hero image" do
      expect(page).to have_selector("[data-testid='app-landing']")
      expect(page).to have_selector("img.app-landing__hero-image[alt='Docket preview'][src*='docket-hero']")
    end

    it "Shows the About section with three titled cards" do
      expect(page).to have_selector("[data-testid='app-landing-about-1'] h2", text: "A List For Everything")
      expect(page).to have_selector("[data-testid='app-landing-about-2'] h2", text: "Share The Load")
      expect(page).to have_selector("[data-testid='app-landing-about-3'] h2", text: "See What's Due")
    end

    it "Shows the left nav, with its own link back to this page and a User Guide link" do
      within("[data-testid='left-nav']") do
        expect(page).to have_selector("[data-testid='left-nav-docket-h3']", text: "Docket")
        expect(page).to have_link("Docket", href: docket_path)
        expect(page).to have_link("User Guide", href: user_guide_path)
      end
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Shows no other app's left nav links" do
      visit docket_path
      within("[data-testid='left-nav']") do
        expect(page).not_to have_link("Chronicle", href: chronicle_path)
        expect(page).not_to have_link("Cookbook", href: cookbook_path)
        expect(page).not_to have_link("Dossier", href: dossier_path)
        expect(page).not_to have_link("Occasions", href: event_tracker_path)
        expect(page).not_to have_link("Snag", href: snag_path)
      end
    end

    it "Shows an App User the views and no Actions section (Block 0 has none for anyone)" do
      sign_in_as(uno)
      visit docket_path
      within("[data-testid='left-nav']") do
        expect(page).to have_link("Docket", href: docket_path)
        expect(page).not_to have_selector("[data-testid='left-nav-actions-h2']")
      end
    end
  end

  # 3) Alternative Paths ───────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Is reachable from the 'Personal Apps' menu" do
      visit root_path
      click_button "Personal Apps"
      within("[data-testid='top-nav-personal-apps-menu']") { click_link href: docket_path }
      expect(page).to have_current_path(docket_path)
    end

    it "Is reachable by a signed-in Content Creator, in the light (Personal) theme" do
      sign_in_as(charlie)
      visit docket_path
      expect(page).to have_selector("h1.page-title", text: "Docket")
      expect(page).to have_css("body[data-theme='personal']")
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Is public: a guest sees it without signing in" do
      visit docket_path
      expect(page).to have_current_path(docket_path)
      expect(page).to have_link("Sign In", href: new_session_path)
    end
  end
end
