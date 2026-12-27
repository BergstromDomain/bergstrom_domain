# spec/features/pages/chronicle_spec.rb
require "rails_helper"

RSpec.describe "Chronicle", type: :feature do
  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    before { visit chronicle_path }

    it "Shows the 'Chronicle' title" do
      expect(page).to have_selector("h1.page-title", text: "Chronicle")
    end

    it "Shows the tag line as the subtitle" do
      expect(page).to have_selector(".page-header__subtitle", text: "Write, publish, and share blog posts.")
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    # Snag #51: the editor does text, images and links, not videos, tables or embedded documents.
    it "Doesn't promise videos, tables or embedded documents" do
      visit chronicle_path
      within("[data-testid='app-landing-about-1']") do
        expect(page).to have_content("formatted editor — text, images and links.")
        expect(page).to have_no_content(/video|table|embedded/i)
      end
    end

    it "Shows no other app's left nav links" do
      visit chronicle_path
      within("[data-testid='left-nav']") do
        expect(page).to have_css("[data-testid='left-nav-chronicle-h3']")
        expect(page).not_to have_css("[data-testid='left-nav-event-tracker-h3']")
        expect(page).not_to have_link(href: event_tracker_path)
        expect(page).not_to have_link(href: cookbook_path)
        expect(page).not_to have_link(href: dossier_path)
      end
    end
  end

  # 3) Alternative Paths ───────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Is reachable from the 'Personal Apps' menu" do
      visit root_path
      click_button "Personal Apps"
      within("[data-testid='top-nav-personal-apps-menu']") { click_link href: chronicle_path }
      expect(page).to have_current_path(chronicle_path)
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Shows 'Uno User', signed in, the same title and tag line as 'Gary Guest'" do
      uno = create(:user)
      sign_in_as(uno)
      visit chronicle_path
      expect(page).to have_current_path(chronicle_path)
      expect(page).to have_selector("h1.page-title", text: "Chronicle")
      expect(page).to have_selector(".page-header__subtitle", text: "Write, publish, and share blog posts.")
      expect(page).not_to have_link("Sign In", href: new_session_path)
    end
  end
end
