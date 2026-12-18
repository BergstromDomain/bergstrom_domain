# spec/features/snag/report_snag_spec.rb
require "rails_helper"

RSpec.describe "Report A Snag", type: :feature do
  let(:uno)     { create(:user) }
  let(:charlie) { create(:user, :content_creator) }
  let(:adam)    { create(:user, :admin) }

  # Trix is driven through its own API (see spec/features/blog_posts/comment_blog_post_spec.rb).
  def set_trix(selector, text)
    field = find(selector, visible: true, wait: 10)
    page.execute_script(<<~JS, field["id"], text)
      const editor = document.getElementById(arguments[0]).editor
      editor.setSelectedRange([0, editor.getDocument().toString().length])
      editor.insertString(arguments[1])
    JS
    expect(page).to have_field(field["input"], type: :hidden, with: /#{Regexp.escape(text)}/, wait: 10)
  end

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
      click_link "Report A Snag", match: :first

      fill_in_report
      click_button "Report A Snag"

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
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Refuses a snag without a Summary, keeping the Description", js: true do
      sign_in_and_settle(uno)
      visit new_snag_snag_path
      fill_in_report(summary: "")
      click_button "Report A Snag"

      expect(page).to have_selector("[data-testid='form-errors']", text: "Summary can't be blank", wait: 10)
      expect(page).to have_field("snag[description]", type: :hidden, with: /I clicked Save/)
      expect(Snag.count).to eq(0)
    end
  end

  # 3) Alternative Paths ──────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Reports from the left nav's Report A Snag link" do
      sign_in_as(charlie)
      visit snag_path
      within("[data-testid='left-nav']") { click_link "Report A Snag" }
      expect(page).to have_current_path(new_snag_snag_path)
      expect(page).to have_selector("h1.page-title", text: "Report A Snag")
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Disables the button while reporting, so a double click reports once", js: true do
      sign_in_and_settle(uno)
      visit new_snag_snag_path
      fill_in_report
      expect(page).to have_button("Report A Snag")
      expect(find_button("Report A Snag")["data-turbo-submits-with"]).to eq("Reporting…")

      page.execute_script(<<~JS)
        const button = document.querySelector("[data-testid='snag-submit']")
        button.click()
        button.click()
      JS
      expect(page).to have_selector("[data-testid='flash-success']", text: "has been successfully reported", wait: 10)
      expect(Snag.count).to eq(1)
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
