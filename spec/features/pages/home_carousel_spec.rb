# spec/features/pages/home_carousel_spec.rb
require "rails_helper"

# Home page Block 3: the rings of app cards (carousel_controller.js). Only the front card opens its app;
# Next, Previous, the arrow keys, a drag or a click on a side card turn the ring; it never turns by itself;
# with "reduce motion" on it lies flat. Chrome's window is 1400 px wide (ScreenCapture::WINDOW_SIZE), so
# the rings are 3D here; on phones they are a swipe row (checked by hand).
RSpec.describe "Home carousel", type: :feature, js: true do
  def ring_css = "[data-testid='home-ring-personal']"

  def ring = find(ring_css)

  def front_brand
    ring.find("[data-testid='home-card'][data-front='true'] .home-card__name").text
  end

  def ready
    visit root_path
    expect(page).to have_css("#{ring_css}[data-carousel-ready='true']")
  end

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    before { ready }

    it "Turns the ring with Next" do
      expect(front_brand).to eq("Chronicle")
      before_turn = ring.find(".home-ring__track")[:style]

      js_click("home-ring-personal-next")

      expect(ring).to have_css("[data-testid='home-card'][data-front='true']", text: "Cookbook")
      expect(ring.find(".home-ring__track")[:style]).not_to eq(before_turn)
    end

    it "Opens the app on the front card" do
      ring.find("[data-testid='home-card'][data-front='true'] a").click

      expect(page).to have_current_path(chronicle_path)
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    before { ready }

    it "Keeps the cards behind the front one out of the Tab order" do
      tabbable = ring.all("[data-testid='home-card'] a").reject { |link| link[:tabindex] == "-1" }
      expect(tabbable.map(&:text).join).to include("Chronicle")
      expect(tabbable.size).to eq(1)

      js_click("home-ring-personal-next")

      expect(ring).to have_css("[data-testid='home-card'][data-front='true'] a:not([tabindex='-1'])", text: "Cookbook")
      expect(ring).to have_css("[data-testid='home-card'] a[tabindex='-1']", text: "Chronicle")
    end
  end

  # 3) Alternative Paths ──────────────────────────────────────────────────────
  describe "Alternative Paths" do
    before { ready }

    it "Turns the ring with Previous and the arrow keys" do
      js_click("home-ring-personal-previous")
      expect(ring).to have_css("[data-testid='home-card'][data-front='true']", text: "Snag")

      ring.find(".home-ring__stage").send_keys(:arrow_right)
      expect(ring).to have_css("[data-testid='home-card'][data-front='true']", text: "Chronicle")

      ring.find(".home-ring__stage").send_keys(:arrow_right)
      expect(ring).to have_css("[data-testid='home-card'][data-front='true']", text: "Cookbook")

      ring.find(".home-ring__stage").send_keys(:arrow_left)
      expect(ring).to have_css("[data-testid='home-card'][data-front='true']", text: "Chronicle")
    end

    it "Brings a side card to the front instead of opening it" do
      page.execute_script(<<~JS)
        document.querySelector("#{ring_css} [data-testid='home-card'][data-index='1'] a").click()
      JS

      expect(ring).to have_css("[data-testid='home-card'][data-front='true']", text: "Cookbook")
      expect(page).to have_current_path(root_path)
    end

    it "Turns the ring by dragging" do
      stage = ring.find(".home-ring__stage")
      page.driver.browser.action
          .move_to(stage.native).click_and_hold.move_by(-250, 0).release.perform

      expect(ring).to have_css("[data-testid='home-card'][data-front='true']", text: "Cookbook")
      expect(page).to have_current_path(root_path)
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Turns all the way round" do
      ready
      %w[Cookbook Docket Occasions Snag Chronicle].each do |brand|
        js_click("home-ring-personal-next")
        expect(ring).to have_css("[data-testid='home-card'][data-front='true']", text: brand)
      end
    end

    context "With reduce motion on" do
      before do
        page.driver.browser.execute_cdp("Emulation.setEmulatedMedia",
                                        features: [ { name: "prefers-reduced-motion", value: "reduce" } ])
      end

      after { page.driver.browser.execute_cdp("Emulation.setEmulatedMedia", features: []) }

      it "Lays the rings flat" do
        ready

        transform = page.evaluate_script("getComputedStyle(document.querySelector(\"#{ring_css} .home-ring__track\")).transform")
        expect(transform).to eq("none")
        expect(page).to have_no_css("[data-testid='home-ring-personal-next']", visible: :visible)
        expect(ring.all("[data-testid='home-card'] a").map { |link| link[:tabindex] }.compact).to be_empty
      end
    end
  end
end
