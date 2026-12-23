# spec/features/snag/all_snags_spec.rb
require "rails_helper"

# Snag Block 3: All Snags, every snag for admins, filtered and sorted (Snag_App.md, TEST DESIGN Block 3).
RSpec.describe "All Snags", type: :feature do
  let(:uno)     { create(:user, first_name: "Uno", last_name: "User") }
  let(:charlie) { create(:user, :content_creator, first_name: "Charlie", last_name: "Content") }
  let(:adam)    { create(:user, :admin) }

  def rows
    all("[data-testid='all-snag-row']")
  end

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Shows 25 of 30 open snags with the count and a link to the next page" do
      create_list(:snag, 30, user: uno)
      sign_in_as(adam)
      visit snag_snags_path

      expect(rows.size).to eq(25)
      expect(page).to have_selector("[data-testid='snag-count']", text: "Showing 1–25 of 30 open snags")
      expect(page).to have_selector("[data-testid='snag-pages'] a", text: "2")
    end

    it "Shows the rest on page 2" do
      create_list(:snag, 30, user: uno)
      sign_in_as(adam)
      visit snag_snags_path
      within("[data-testid='snag-pages']") { click_link "2" }

      expect(rows.size).to eq(5)
      expect(page).to have_selector("[data-testid='snag-count']", text: "Showing 26–30 of 30 open snags")
    end

    it "Lists every open snag with its Priority and Reporter, newest first" do
      create(:snag, user: uno, summary: "Uno's older snag", priority: :high, created_at: 2.days.ago)
      create(:snag, user: charlie, summary: "Charlie's newer snag", created_at: 1.day.ago)
      create(:snag, user: uno, summary: "Already fixed", status: :done)
      sign_in_as(adam)
      visit snag_path
      within("[data-testid='left-nav']") { click_link "All Snags" }

      expect(page).to have_current_path(snag_snags_path)
      expect(page).to have_selector("h1.page-title", text: "All Snags")
      expect(rows.size).to eq(2)
      within(rows[0]) do
        expect(page).to have_link("Charlie's newer snag")
        expect(page).to have_selector("[data-testid='all-snag-priority']", text: "Medium")
        expect(page).to have_selector("[data-testid='all-snag-reporter']", text: "Charlie Content")
      end
      within(rows[1]) do
        expect(page).to have_link("Uno's older snag")
        expect(page).to have_selector("[data-testid='all-snag-priority']", text: "High")
        expect(page).to have_selector("[data-testid='all-snag-reporter']", text: "Uno User")
      end
      expect(page).not_to have_text("Already fixed")
    end

    it "Filters by Status, App, Type, Priority and Reporter together" do
      create(:snag, user: uno, summary: "The one", status: :blocked, app: "dossier", kind: :new_feature, priority: :high)
      create(:snag, user: charlie, summary: "Other reporter", status: :blocked, app: "dossier", kind: :new_feature, priority: :high)
      create(:snag, user: uno, summary: "Other priority", status: :blocked, app: "dossier", kind: :new_feature, priority: :low)
      create(:snag, user: uno, summary: "Other type", status: :blocked, app: "dossier", kind: :bug, priority: :high)
      create(:snag, user: uno, summary: "Other app", status: :blocked, app: "recipes", kind: :new_feature, priority: :high)
      create(:snag, user: uno, summary: "Other status", status: :new, app: "dossier", kind: :new_feature, priority: :high)
      sign_in_as(adam)
      visit snag_snags_path

      select "Blocked", from: "Status"
      select "Dossier", from: "App"
      select "New Feature", from: "Type"
      select "High", from: "Priority"
      select "Uno User", from: "Reporter"
      click_button "Apply Filters"

      expect(rows.size).to eq(1)
      expect(page).to have_link("The one")
    end

    it "Sorts by clicking the Priority heading, then back, keeping the filters" do
      create(:snag, summary: "Blocked low", status: :blocked, priority: :low)
      create(:snag, summary: "Blocked critical", status: :blocked, priority: :critical)
      create(:snag, summary: "New high", status: :new, priority: :high)
      sign_in_as(adam)
      visit snag_snags_path
      select "Blocked", from: "Status"
      click_button "Apply Filters"

      click_link "Priority"
      expect(page).to have_link("Priority ▲")
      expect(all("[data-testid='all-snag-summary']").map(&:text)).to eq([ "Blocked critical", "Blocked low" ])
      expect(page).to have_select("Status", selected: "Blocked")

      click_link "Priority ▲"
      expect(page).to have_link("Priority ▼")
      expect(all("[data-testid='all-snag-summary']").map(&:text)).to eq([ "Blocked low", "Blocked critical" ])
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Sends an app user who opens All Snags back to My Snags" do
      sign_in_as(uno)
      visit snag_snags_path
      expect(page).to have_current_path(mine_snag_snags_path)
      expect(page).to have_text("Not authorised.")
    end
  end

  # 3) Alternative Paths ──────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Keeps the filters and the sort on page 2" do
      create_list(:snag, 27, user: uno, priority: :high)
      create(:snag, user: uno, priority: :low, summary: "Low one")
      sign_in_as(adam)
      visit snag_snags_path(priority: "high", sort: "number", direction: "asc")
      within("[data-testid='snag-pages']") { click_link "2" }

      expect(page).to have_selector("[data-testid='snag-count']", text: "Showing 26–27 of 27 snags matching these filters")
      expect(page).to have_select("Priority", selected: "High")
      expect(page).not_to have_text("Low one")
      expect(URI.parse(current_url).query).to include("sort=number", "direction=asc")
    end

    it "Starts again at page 1 when re-sorting from page 2" do
      create_list(:snag, 30, user: uno)
      sign_in_as(adam)
      visit snag_snags_path(page: 2)
      find("[data-testid='sort-priority']").click

      expect(URI.parse(current_url).query.to_s).not_to include("page=")
      expect(rows.size).to eq(25)
    end

    it "Starts again at page 1 when filters are applied from page 2" do
      create_list(:snag, 30, user: uno)
      sign_in_as(adam)
      visit snag_snags_path(page: 2)
      select "Medium", from: "Priority"
      click_button "Apply Filters"

      expect(URI.parse(current_url).query.to_s).not_to include("page=")
      expect(page).to have_selector("[data-testid='snag-count']", text: "Showing 1–25 of 30 snags matching these filters")
    end

    it "Counts a chosen filter as matching these filters" do
      create_list(:snag, 3, user: uno, kind: :new_feature)
      create(:snag, user: uno, kind: :bug)
      sign_in_as(adam)
      visit snag_snags_path
      select "New Feature", from: "Type"
      click_button "Apply Filters"

      expect(page).to have_selector("[data-testid='snag-count']", text: "3 snags matching these filters")
    end

    it "Clear Filters goes back to the open snags" do
      create(:snag, summary: "Still open")
      create(:snag, summary: "All done", status: :done)
      sign_in_as(adam)
      visit snag_snags_path

      select "Done", from: "Status"
      click_button "Apply Filters"
      expect(page).to have_link("All done")
      expect(page).not_to have_link("Still open")

      click_link "Clear Filters"
      expect(page).to have_link("Still open")
      expect(page).not_to have_link("All done")
    end

    it "Goes Back from a snag to All Snags" do
      snag = create(:snag, user: uno, summary: "Uno's snag")
      sign_in_as(adam)
      visit snag_snags_path

      click_link "Uno's snag"
      expect(page).to have_current_path(snag_snag_path(snag))
      click_link "Back"
      expect(page).to have_current_path(snag_snags_path)
    end

    it "Keeps the sort when filters are applied" do
      create(:snag, summary: "Low bug", priority: :low, kind: :bug)
      create(:snag, summary: "Critical bug", priority: :critical, kind: :bug)
      create(:snag, summary: "A wish", priority: :high, kind: :new_feature)
      sign_in_as(adam)
      visit snag_snags_path
      click_link "Priority"

      select "Bug", from: "Type"
      click_button "Apply Filters"
      expect(all("[data-testid='all-snag-summary']").map(&:text)).to eq([ "Critical bug", "Low bug" ])
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Shows exactly 25 snags on one page, with the count and no page links" do
      create_list(:snag, 25, user: uno)
      sign_in_as(adam)
      visit snag_snags_path

      expect(rows.size).to eq(25)
      expect(page).to have_selector("[data-testid='snag-count']", text: "25 open snags")
      expect(page).not_to have_selector("[data-testid='snag-pages']")
    end

    it "Says 'No open snags.' when every snag is closed and no filter is chosen" do
      create(:snag, status: :done)
      create(:snag, status: :wont_do)
      sign_in_as(adam)
      visit snag_snags_path
      expect(page).to have_selector("[data-testid='all-snags-empty']", text: "No open snags.")
    end

    it "Shows 'No snags have been reported yet.' when there are none" do
      sign_in_as(adam)
      visit snag_snags_path
      expect(page).to have_selector("[data-testid='all-snags-empty']", text: "No snags have been reported yet.")
      expect(page).not_to have_selector("[data-testid='all-snags-table']")
    end

    it "Shows 'No snags match these filters.' when a filter finds nothing, keeping the filter" do
      create(:snag, kind: :bug)
      sign_in_as(adam)
      visit snag_snags_path

      select "New Feature", from: "Type"
      click_button "Apply Filters"
      expect(page).to have_selector("[data-testid='all-snags-empty']", text: "No snags match these filters.")
      expect(page).to have_select("Type", selected: "New Feature")
    end
  end
end
