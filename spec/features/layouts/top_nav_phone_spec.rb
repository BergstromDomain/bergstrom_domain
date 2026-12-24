# spec/features/layouts/top_nav_phone_spec.rb
require "rails_helper"

# On a phone the top bar fits the screen (Snag #114, Nik's Option A 2026-12-24): below 40rem the Personal
# Apps, Professional Apps, Info (and System Admin) menus fold into one Menu button, and the user's
# picture or Sign In stays on the right. It was 465px wide on a 390px phone, so pages scrolled sideways.
RSpec.describe "Top nav at phone width", type: :feature, js: true do
  let(:sam) { create(:user, :system_admin) }

  before { page.current_window.resize_to(390, 844) }
  after  { page.current_window.resize_to(*ScreenCapture::WINDOW_SIZE) }

  def page_scrolls_sideways?
    page.evaluate_script("document.documentElement.scrollWidth > window.innerWidth")
  end

  def menu
    find("[data-testid='top-nav-menu-list']", visible: :all)
  end

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Fits the screen, with one Menu button and Sign In" do
      visit root_path

      expect(page).to have_css("[data-testid='top-nav-menu-button']", visible: :visible)
      expect(page).to have_css("[data-testid='top-nav-sign-in']", visible: :visible)
      expect(page).to have_no_button("Personal Apps")
      expect(page_scrolls_sideways?).to be(false)
    end

    it "Opens Menu on every app and the Info pages" do
      visit root_path
      js_click("top-nav-menu-button")

      expect(menu).to have_link("Cookbook", href: cookbook_path)
      expect(menu).to have_link("Dossier", href: dossier_path)
      expect(menu).to have_link("About", href: about_path)
      expect(menu).to have_link("User Guide", href: guide_pages_path)
      expect(menu).to have_css(".top-nav-menu__heading", text: /\APersonal Apps\z/i)
      expect(menu).to have_css(".top-nav-menu__heading", text: /\AProfessional Apps\z/i)
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Doesn't show Gary the System Admin section" do
      visit root_path
      js_click("top-nav-menu-button")

      expect(menu).to have_link("About")
      expect(menu).to have_no_css(".top-nav-menu__heading", text: /\ASystem Admin\z/i)
    end
  end

  # 3) Alternative Paths ───────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Shows Sam the System Admin section, and his menu still fits on Dossier" do
      sign_in_as(sam)
      expect(page).to have_css("[data-testid='user-thumbnail-dropdown']", wait: 8)
      visit dossier_path
      js_click("top-nav-menu-button")

      expect(menu).to have_link("User Management", href: system_admin_users_path)
      expect(page_scrolls_sideways?).to be(false)
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Shows the separate menus, not Menu, on a wide window" do
      page.current_window.resize_to(*ScreenCapture::WINDOW_SIZE)
      visit root_path

      expect(page).to have_button("Personal Apps")
      expect(page).to have_no_css("[data-testid='top-nav-menu-button']", visible: :visible)
    end
  end
end
