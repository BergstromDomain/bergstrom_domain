# spec/features/pages/home_carousel_spec.rb
require "rails_helper"

# Home page Block 3: the rings of app cards (carousel_controller.js). Only the front card opens its app;
# Next, Previous, the arrow keys, a drag or a click on a side card turn the ring; it never turns by itself;
# with "reduce motion" on it lies flat. Chrome's window is 1400 px wide (ScreenCapture::WINDOW_SIZE), so
# the rings are 3D here; on phones they are a swipe row (checked by hand).
RSpec.describe "Home carousel", type: :feature, js: true do
  def ring_css = "[data-testid='home-ring-personal']"

  def ring = find(ring_css)

  def front(testid = "home-ring-personal") = "[data-testid='#{testid}'] [data-testid='home-card'][data-front='true']"

  # A JS click: a native click on a 3D-turned card can dispatch nothing (spec/support/js_click_helper.rb).
  def click_card_link(selector)
    page.execute_script("document.querySelector(arguments[0]).click()", "#{selector} a")
  end

  def ready
    visit root_path
    expect(page).to have_css("#{ring_css}[data-carousel-ready='true']")
  end

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    before { ready }

    it "Turns the ring with Next" do
      expect(page).to have_css(front, text: "Chronicle")
      before_turn = ring.find(".home-ring__track")[:style]

      js_click("home-ring-personal-next")

      expect(ring).to have_css("[data-testid='home-card'][data-front='true']", text: "Cookbook")
      expect(ring.find(".home-ring__track")[:style]).not_to eq(before_turn)
    end

    it "Opens the app on the front card" do
      click_card_link(front)

      expect(page).to have_current_path(chronicle_path)
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    before { ready }

    it "Keeps the cards behind the front one out of the Tab order" do
      expect(ring).to have_css("[data-testid='home-card'] a:not([tabindex='-1'])", count: 1)
      expect(ring).to have_css("[data-testid='home-card'][data-front='true'] a:not([tabindex='-1'])", text: "Chronicle")

      js_click("home-ring-personal-next")

      expect(ring).to have_css("[data-testid='home-card'][data-front='true'] a:not([tabindex='-1'])", text: "Cookbook")
      expect(ring).to have_css("[data-testid='home-card'] a:not([tabindex='-1'])", count: 1)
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
      click_card_link("#{ring_css} [data-testid='home-card'][data-index='1']")

      expect(ring).to have_css("[data-testid='home-card'][data-front='true']", text: "Cookbook")
      expect(page).to have_current_path(root_path)
      expect(page).to have_css("#{ring_css}[data-carousel-ready='true']")
    end

    it "Turns the ring by dragging" do
      stage = ring.find(".home-ring__stage")
      width = ring.find(front).native.size.width
      page.driver.browser.action
          .move_to(stage.native).click_and_hold.move_by(-(width + 10), 0).release.perform

      expect(ring).to have_css("[data-testid='home-card'][data-front='true']", text: "Cookbook")
      expect(page).to have_current_path(root_path)
      expect(page).to have_css("#{ring_css}[data-carousel-ready='true']")
    end

    it "Turns a Coming Soon ring on its own" do
      soon = AppCatalog.upcoming_personal.map(&:brand)
      expect(page).to have_css("[data-testid='home-ring-personal-soon'][data-carousel-ready='true']")
      expect(page).to have_css("[data-testid='home-ring-professional-soon'][data-carousel-ready='true']")

      js_click("home-ring-personal-soon-next")

      expect(page).to have_css(front("home-ring-personal-soon"), text: soon.second)
      expect(page).to have_css(front, text: "Chronicle")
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

    # Snag #117: a drag released off the ring has its click land outside the cards, so nothing swallows it;
    # the drag must still be forgotten, or the next Enter on the front link is swallowed instead.
    it "Opens the front app with Enter after a drag that ended below the ring" do
      ready
      stage = ring.find(".home-ring__stage")
      width = ring.find(front).native.size.width
      below = stage.native.size.height / 2 + 20
      page.driver.browser.action
          .move_to(stage.native).click_and_hold.move_by(-(width + 10), 0).move_by(0, below).release.perform
      expect(page).to have_css(front, text: "Cookbook")

      ring.find("#{front} a").send_keys(:enter)

      expect(page).to have_current_path(cookbook_path)
    end

    it "Leaves the ring where it is after a small drag" do
      ready
      page.driver.browser.action
          .move_to(ring.find(".home-ring__stage").native).click_and_hold.move_by(-15, 0).release.perform

      expect(page).to have_css(front, text: "Chronicle")
      # Still on the home page: the ring turns, so the drag's click didn't open Chronicle.
      js_click("home-ring-personal-next")
      expect(page).to have_css(front, text: "Cookbook")
    end

    context "At phone width" do
      after { page.current_window.resize_to(*ScreenCapture::WINDOW_SIZE) }

      it "Lays the ring flat, every card opening its app, and turns it 3D again on a wide window" do
        ready
        page.current_window.resize_to(390, 900)

        expect(page).to have_no_css("#{ring_css}.home-ring--3d")
        expect(ring).to have_no_css("[data-testid='home-card'] a[tabindex]")

        page.current_window.resize_to(*ScreenCapture::WINDOW_SIZE)
        expect(page).to have_css("#{ring_css}.home-ring--3d")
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
        %w[home-ring-personal home-ring-personal-soon home-ring-professional-soon].each do |testid|
          expect(page).to have_no_css("[data-testid='#{testid}-next']", visible: :visible)
        end
        expect(ring).to have_no_css("[data-testid='home-card'] a[tabindex]")
      end

      it "Opens any card's app, not only the first" do
        ready
        click_card_link("#{ring_css} [data-testid='home-card'][data-index='2']")

        expect(page).to have_current_path(docket_path)
      end
    end
  end
end
