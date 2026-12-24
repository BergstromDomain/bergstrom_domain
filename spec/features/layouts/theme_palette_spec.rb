# spec/features/layouts/theme_palette_spec.rb
require "rails_helper"

# The themes reach the browser (Snag #35): theme_tokens_spec reads the stylesheet and theme_helper_spec
# the data-theme value, but only a browser shows that the Professional (dark) values are applied.
RSpec.describe "Theme palette in the browser", type: :feature, js: true do
  def body_background
    page.evaluate_script("getComputedStyle(document.body).backgroundColor")
  end

  def luminance(rgb)
    r, g, b = rgb.scan(/\d+/).first(3).map(&:to_i)
    (0.2126 * r) + (0.7152 * g) + (0.0722 * b)
  end

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Shows Gary Guest Dossier dark and Chronicle light" do
      visit dossier_path
      expect(page).to have_css("body[data-theme='professional']")
      dossier = body_background

      visit chronicle_path
      expect(page).to have_css("body[data-theme='personal']")
      chronicle = body_background

      expect(dossier).not_to eq(chronicle)
      expect(luminance(dossier)).to be < luminance(chronicle)
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Doesn't carry the dark palette over to a Personal app after leaving Dossier" do
      visit dossier_path
      expect(page).to have_css("body[data-theme='professional']")
      dossier = body_background

      # Through the Personal Apps menu, so Turbo swaps the body without a full page load: a marker on
      # window survives a Turbo visit, not a full load.
      page.execute_script("window.__noFullLoad = true")
      page.execute_script(%(document.querySelector("[data-testid='top-nav-personal-apps-menu'] a[href='#{cookbook_path}']").click()))
      expect(page).to have_current_path(cookbook_path)
      expect(page).to have_css("body[data-theme='personal']")
      expect(body_background).not_to eq(dossier)
      expect(luminance(body_background)).to be > luminance(dossier)
      expect(page.evaluate_script("window.__noFullLoad")).to be(true)
    end
  end

  # 3) Alternative Paths ──────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Gives the home page, outside any app, the light palette" do
      visit chronicle_path
      expect(page).to have_css("body[data-theme='personal']")
      chronicle = body_background

      visit root_path
      expect(page).to have_css("body[data-theme='personal']")
      expect(body_background).to eq(chronicle)
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Keeps the page text readable on the dark background" do
      visit dossier_path
      expect(page).to have_css("body[data-theme='professional']")
      text = page.evaluate_script("getComputedStyle(document.body).color")
      expect(luminance(text)).to be > luminance(body_background)
    end
  end
end
