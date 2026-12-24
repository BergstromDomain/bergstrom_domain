# spec/features/layouts/left_nav_height_spec.rb
require "rails_helper"

# The left nav fills the space between the top bar and the footer and scrolls inside it (Snag #8): at
# 100vh it started below the top bar, so its last links sat behind the footer and couldn't be reached.
RSpec.describe "Left nav height", type: :feature, js: true do
  after { page.current_window.resize_to(*ScreenCapture::WINDOW_SIZE) }

  def rect(testid)
    page.evaluate_script("JSON.stringify(document.querySelector('[data-testid=\"#{testid}\"]').getBoundingClientRect())")
        .then { |json| JSON.parse(json) }
  end

  def footer_top
    page.evaluate_script("document.querySelector('footer').getBoundingClientRect().top")
  end

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Ends the left nav above the footer on a short window" do
      page.current_window.resize_to(1400, 757)
      visit cookbook_path
      expect(page).to have_css("[data-testid='left-nav']")

      expect(rect("left-nav")["bottom"]).to be <= footer_top + 1
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Lets the last link be scrolled into view above the footer" do
      page.current_window.resize_to(1400, 600)
      visit cookbook_path
      expect(page).to have_css("[data-testid='left-nav']")

      overflows = page.evaluate_script("(n => n.scrollHeight > n.clientHeight)(document.querySelector('[data-testid=\"left-nav\"]'))")
      expect(overflows).to be(true), "the nav doesn't overflow at this size, so the scroll proves nothing"
      page.execute_script("const nav = document.querySelector('[data-testid=\"left-nav\"]'); nav.scrollTop = nav.scrollHeight")
      last_bottom = page.evaluate_script(<<~JS)
        (() => { const links = document.querySelectorAll('[data-testid="left-nav"] .left-nav-link');
                 return links[links.length - 1].getBoundingClientRect().bottom })()
      JS
      expect(last_bottom).to be <= footer_top + 1
    end
  end
end
