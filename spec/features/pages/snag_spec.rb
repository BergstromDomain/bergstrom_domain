# spec/features/pages/snag_spec.rb
require "rails_helper"

RSpec.describe "Snag", type: :feature do
  let(:uno)     { create(:user) }
  let(:charlie) { create(:user, :content_creator) }
  let(:adam)    { create(:user, :admin) }

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    before { visit snag_path }

    it "Shows the Snag heading and its tag line as the subtitle" do
      expect(page).to have_selector("h1.page-title", text: "Snag")
      expect(page).to have_selector(".page-header__subtitle", text: "Report what's wrong with the site and follow it to a fix.")
    end

    it "Renders via the shared app landing template with the Snag hero image" do
      expect(page).to have_selector("[data-testid='app-landing']")
      expect(page).to have_selector("img.app-landing__hero-image[alt='Snag preview'][src*='snag-hero']")
    end

    it "Shows the About section with three titled cards" do
      expect(page).to have_selector("[data-testid='app-landing-about-1'] h2", text: "Spotted Something Wrong?")
      expect(page).to have_selector("[data-testid='app-landing-about-2'] h2", text: "Follow It To A Fix")
      expect(page).to have_selector("[data-testid='app-landing-about-3'] h2", text: "A Better Site For Everyone")
    end

    it "Shows a signed-in user the Report A Snag button and the left nav's Report A Snag action" do
      sign_in_as(uno)
      visit snag_path
      expect(page).to have_link("Report A Snag", href: new_snag_snag_path, count: 2)
      within("[data-testid='left-nav']") do
        expect(page).to have_selector("[data-testid='left-nav-actions-h2']")
        expect(page).to have_link("Report A Snag", href: new_snag_snag_path)
      end
    end

    it "Shows a content creator the same Report A Snag button" do
      sign_in_as(charlie)
      visit snag_path
      expect(page).to have_link("Report A Snag", href: new_snag_snag_path, count: 2)
    end

    it "Shows the left nav, with its own link back to this page and a User Guide link" do
      within("[data-testid='left-nav']") do
        expect(page).to have_selector("[data-testid='left-nav-snag-h3']", text: "Snag")
        expect(page).to have_link("Snag", href: snag_path)
        expect(page).to have_link("User Guide", href: user_guide_path)
      end
    end

    it "Shows the All Snags link to an admin" do
      sign_in_as(adam)
      visit snag_path
      within("[data-testid='left-nav']") { expect(page).to have_link("All Snags", href: snag_snags_path) }
    end

    it "Shows the All Snags link to a system admin" do
      sign_in_as(create(:user, :system_admin))
      visit snag_path
      within("[data-testid='left-nav']") { expect(page).to have_link("All Snags", href: snag_snags_path) }
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Shows no other app's left nav links" do
      visit snag_path
      within("[data-testid='left-nav']") do
        expect(page).not_to have_link("Chronicle", href: chronicle_path)
        expect(page).not_to have_link("Cookbook", href: cookbook_path)
        expect(page).not_to have_link("Dossier", href: dossier_path)
        expect(page).not_to have_link("Docket", href: docket_path)
        expect(page).not_to have_link("Occasions", href: event_tracker_path)
      end
    end

    # Snag #93: no button without a reason.
    it "Tells Uno that reporting is turned off when Uno's Snag permission refuses creating" do
      create(:app_permission, user: uno, app_name: "snag", can_create: false)
      sign_in_as(uno)
      visit snag_path

      within("[data-testid='snag-landing-actions']") do
        expect(page).to have_css("[data-testid='snag-landing-reporting-off']", text: "Reporting is turned off for your account.")
        expect(page).to have_no_link("Report A Snag")
      end
    end

    # A System Admin creates whatever the override says (Policy#can_create?), so never sees the message.
    it "Still shows Sam Report A Snag with the same override, without the turned-off message" do
      sam = create(:user, :system_admin)
      create(:app_permission, user: sam, app_name: "snag", can_create: false)
      sign_in_as(sam)
      visit snag_path

      within("[data-testid='snag-landing-actions']") do
        expect(page).to have_link("Report A Snag", href: new_snag_snag_path)
        expect(page).to have_no_css("[data-testid='snag-landing-reporting-off']")
      end
    end

    it "Doesn't show Gary the Report A Snag button or the Actions section" do
      visit snag_path
      expect(page).not_to have_link(href: new_snag_snag_path)
      expect(page).to have_link("Sign In To Report A Snag", href: new_session_path)
      within("[data-testid='left-nav']") do
        expect(page).not_to have_selector("[data-testid='left-nav-actions-h2']")
      end
    end

    it "Hides the All Snags link from Gary" do
      visit snag_path
      expect(page).to have_selector("[data-testid='left-nav-snag-h3']")
      expect(page).not_to have_link(href: snag_snags_path)
    end

    it "Hides the All Snags link from an app user" do
      sign_in_as(uno)
      visit snag_path
      expect(page).to have_link("My Snags")
      expect(page).not_to have_link(href: snag_snags_path)
    end

    it "Hides the All Snags link from a content creator" do
      sign_in_as(charlie)
      visit snag_path
      expect(page).to have_link("My Snags")
      expect(page).not_to have_link(href: snag_snags_path)
    end

    it "Doesn't show Gary the My Snags link" do
      visit snag_path
      expect(page).to have_selector("[data-testid='left-nav-snag-h3']")
      expect(page).not_to have_link("My Snags")
      expect(page).not_to have_link(href: mine_snag_snags_path)
    end
  end

  # 3) Alternative Paths ───────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Is reachable from the 'Personal Apps' menu" do
      visit root_path
      click_button "Personal Apps"
      within("[data-testid='top-nav-personal-apps-menu']") { click_link href: snag_path }
      expect(page).to have_current_path(snag_path)
    end

    it "Is reachable by a signed-in Content Creator, in the light (Personal) theme" do
      sign_in_as(charlie)
      visit snag_path
      expect(page).to have_selector("h1.page-title", text: "Snag")
      expect(page).to have_css("body[data-theme='personal']")
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    # Snag #92: replaces a guest example that repeated the Happy Path.
    it "Sends Uno, signed out, from Report A Snag's address to sign in, then on to the report form" do
      create(:user, first_name: "Uno", last_name: "User", email_address: "uno.user@example.com", password: "password123")
      visit new_snag_snag_path
      expect(page).to have_current_path(new_session_path)

      fill_in "Email address", with: "uno.user@example.com"
      fill_in "Password",      with: "password123"
      click_button "Sign In"

      expect(page).to have_current_path(new_snag_snag_path)
      expect(page).to have_selector("[data-testid='snag-form']")
    end

    it "Shows the left nav's My Snags link to an app user" do
      sign_in_as(uno)
      visit snag_path
      within("[data-testid='left-nav']") { expect(page).to have_link("My Snags", href: mine_snag_snags_path) }
    end

    it "Shows the left nav's My Snags link to an admin" do
      sign_in_as(adam)
      visit snag_path
      within("[data-testid='left-nav']") { expect(page).to have_link("My Snags", href: mine_snag_snags_path) }
    end
  end
end
