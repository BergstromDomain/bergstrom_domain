# spec/features/snag/report_snag_spec.rb
require "rails_helper"

RSpec.describe "Report A Snag", type: :feature do
  let(:uno)     { create(:user) }
  let(:charlie) { create(:user, :content_creator) }
  let(:adam)    { create(:user, :admin) }

  def fill_in_report(summary: "The Save button does nothing")
    fill_in "Summary", with: summary
    set_trix("[data-testid='snag-description-field']", "I clicked Save on a recipe and nothing happened.")
    select "Cookbook", from: "App"
    select "Bug", from: "Type"
  end

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Reports a snag from the landing page and lands on its page with a toast", js: true do
      sign_in_and_settle(uno)
      visit snag_path
      js_click("snag-landing-report")
      expect(page).to have_selector("h1.page-title", text: "Report A Snag", wait: 10)

      fill_in_report
      expect(page).to have_css("trix-toolbar [data-trix-action='attachFiles']")
      js_click("snag-submit")

      expect(page).to have_selector("[data-testid='flash-success']", text: /Snag #\d+ has been successfully reported/, wait: 10)
      snag = Snag.last
      expect(page).to have_selector("[data-testid='flash-success']", text: "Snag ##{snag.id} has been successfully reported")
      expect(page).to have_current_path(snag_snag_path(snag))
      within("[data-testid='snag-details']") do
        expect(page).to have_text("The Save button does nothing")
        expect(page).to have_text("I clicked Save on a recipe and nothing happened.")
        expect(page).to have_selector("[data-testid='snag-app']", text: "Cookbook")
        expect(page).to have_selector("[data-testid='snag-kind']", text: "Bug")
        expect(page).to have_selector("[data-testid='snag-status']", text: "New")
        expect(page).to have_selector("[data-testid='snag-reporter']", text: "#{uno.first_name} #{uno.last_name}")
        expect(page).not_to have_text("Priority")
      end
    end

    it "Gives the Description a large box to type in, with its hint above it", js: true do
      sign_in_and_settle(uno)
      visit new_snag_snag_path
      editor = find("[data-testid='snag-description-field']", visible: true, wait: 10)

      expect(page.evaluate_script("arguments[0].getBoundingClientRect().height", editor)).to be >= 280
      expect(page).to have_selector("[data-testid='snag-description-hint']", text: "What did you do")
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Refuses a snag without a Summary, keeping the Description", js: true do
      sign_in_and_settle(uno)
      visit new_snag_snag_path
      fill_in_report(summary: "")
      js_click("snag-submit")

      expect(page).to have_selector("[data-testid='form-errors']", text: "Summary can't be blank", wait: 10)
      expect(page).to have_field("snag[description]", type: :hidden, with: /I clicked Save/)
      expect(Snag.count).to eq(0)
    end
  end

  # 3) Alternative Paths ──────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Opens the Report A Snag form from the left nav, keeping Snag's left nav" do
      sign_in_as(charlie)
      visit snag_path
      within("[data-testid='left-nav']") { click_link "Report A Snag" }
      expect(page).to have_current_path(new_snag_snag_path)
      expect(page).to have_selector("h1.page-title", text: "Report A Snag")
      within("[data-testid='left-nav']") do
        expect(page).to have_selector("[data-testid='left-nav-snag-h3']")
        expect(page).to have_selector("[data-testid='left-nav-actions-h2']")
      end
    end

    it "Keeps Snag's left nav on a snag's own page" do
      snag = create(:snag, user: charlie)
      sign_in_as(charlie)
      visit snag_snag_path(snag)
      within("[data-testid='left-nav']") { expect(page).to have_selector("[data-testid='left-nav-snag-h3']") }
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Disables the button while reporting, so a double click reports once", js: true do
      sign_in_and_settle(uno)
      visit new_snag_snag_path
      fill_in_report
      expect(page).to have_css("[data-testid='snag-submit'][data-turbo-submits-with='Reporting…']")

      # Snag #94: what stops the second report must be the disabled button. Turbo disables it when the
      # submission starts (turbo:submit-start), not on the click itself, so the second click is sent from
      # that event: the button is checked there, and a click on a disabled button does nothing.
      page.execute_script(<<~JS)
        const button = document.querySelector("[data-testid='snag-submit']")
        document.addEventListener("turbo:submit-start", () => {
          window.snagInFlight = { disabled: button.disabled, label: button.textContent.trim() }
          button.click()
        }, { once: true })
        button.click()
      JS
      expect(page).to have_selector("[data-testid='flash-success']", text: "has been successfully reported", wait: 10)
      expect(page).to have_current_path(snag_snag_path(Snag.first), wait: 10)
      expect(page).to have_selector("[data-testid='snag-details']")
      expect(Snag.count).to eq(1)
      # Turbo Drive keeps the window across the visit, so what the event saw is still there.
      expect(page.evaluate_script("window.snagInFlight")).to eq("disabled" => true, "label" => "Reporting…")
    end

    it "Shows no Delete button, even to an admin" do
      snag = create(:snag, user: uno)
      sign_in_as(adam)
      visit snag_snag_path(snag)
      expect(page).to have_selector("[data-testid='snag-details']")
      expect(page).not_to have_button("Delete")
      expect(page).not_to have_link("Delete")
    end
  end
end
