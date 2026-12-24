# spec/features/layouts/top_nav_phone_spec.rb
require "rails_helper"

# On a phone the top bar fits the screen (Snag #114, Nik's Option A 2026-12-24): below 40rem the Personal
# Apps, Professional Apps, Info (and System Admin) menus fold into one Menu button, and the user's
# picture or Sign In stays on the right. It was 465px wide on a 390px phone, so pages scrolled sideways.
RSpec.describe "Top nav at phone width", type: :feature, js: true do
  let(:adam) { create(:user, :admin) }
  let(:sam)  { create(:user, :system_admin) }

  before { page.current_window.resize_to(390, 844) }
  after  { page.current_window.resize_to(*ScreenCapture::WINDOW_SIZE) }

  # The page frame clips what overflows, so the document never looks wider than the window: measure the
  # top bar itself, which grew with wide page content (Dossier) and pushed the user menu off-screen.
  def top_bar_overflows?
    page.evaluate_script(<<~JS)
      (nav => nav.getBoundingClientRect().right > window.innerWidth || nav.scrollWidth > nav.clientWidth)(document.querySelector('[data-testid="top-nav"]'))
    JS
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
      expect(top_bar_overflows?).to be(false)
    end

    it "Opens Menu on every app and the Info pages" do
      visit root_path
      js_click("top-nav-menu-button")

      (AppCatalog.personal + AppCatalog.professional).each do |app|
        expect(menu).to have_link(app.brand, href: public_send(app.path_helper))
      end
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

    it "Doesn't show Adam, an admin but not a System Admin, the System Admin section" do
      sign_in_and_settle(adam)
      visit root_path
      js_click("top-nav-menu-button")

      expect(menu).to have_link("About")
      expect(menu).to have_no_css(".top-nav-menu__heading", text: /\ASystem Admin\z/i)
      expect(menu).to have_no_link("User Management")
      expect(menu).to have_no_link("Background Jobs")
    end
  end

  # 3) Alternative Paths ───────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Shows Sam the System Admin section, keeps his user menu on the bar, and still fits on Dossier" do
      sign_in_and_settle(sam)
      visit dossier_path
      expect(page).to have_css("[data-testid='user-thumbnail-button']", visible: :visible)
      js_click("top-nav-menu-button")

      expect(menu).to have_link("User Management", href: system_admin_users_path)
      expect(menu).to have_link("Background Jobs", href: mission_control_jobs_path)
      expect(top_bar_overflows?).to be(false)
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
