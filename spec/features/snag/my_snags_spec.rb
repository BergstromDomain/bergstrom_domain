# spec/features/snag/my_snags_spec.rb
require "rails_helper"

# Snag Block 2: My Snags, the signed-in user's own snags (Snag_App.md, TEST DESIGN Block 2).
RSpec.describe "My Snags", type: :feature do
  let(:uno)     { create(:user) }
  let(:ulrika)  { create(:user) }
  let(:charlie) { create(:user, :content_creator) }
  let(:adam)    { create(:user, :admin) }

  def rows
    all("[data-testid='my-snag-row']")
  end

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Pages Uno's own snags, 25 at a time, with the count" do
      create_list(:snag, 27, user: uno)
      sign_in_as(uno)
      visit mine_snag_snags_path

      expect(rows.size).to eq(25)
      expect(page).to have_selector("[data-testid='snag-count']", text: "Showing 1–25 of 27 snags")
      within("[data-testid='snag-pages']") { click_link "2" }
      expect(rows.size).to eq(2)
    end

    it "Lists the user's own snags, newest first, with their App, Type, Status and date" do
      older = create(:snag, user: uno, summary: "Recipe photos are blurry", app: "recipes",
                            created_at: 2.days.ago)
      newer = create(:snag, user: uno, summary: "Add a dark mode", app: "core", kind: :new_feature,
                            status: :in_progress, created_at: 1.day.ago)
      sign_in_as(uno)
      visit snag_path
      within("[data-testid='left-nav']") { click_link "My Snags" }

      expect(page).to have_current_path(mine_snag_snags_path)
      expect(page).to have_selector("h1.page-title", text: "My Snags")
      expect(rows.size).to eq(2)
      within(rows[0]) do
        expect(page).to have_text("##{newer.id}")
        expect(page).to have_link("Add a dark mode", href: snag_snag_path(newer))
        expect(page).to have_text("Core")
        expect(page).to have_text("New Feature")
        expect(page).to have_selector("[data-testid='my-snag-status']", text: "In Progress")
        expect(page).to have_text(I18n.l(newer.created_at.to_date, format: :long))
      end
      within(rows[1]) do
        expect(page).to have_link("Recipe photos are blurry", href: snag_snag_path(older))
        expect(page).to have_text("Cookbook")
        expect(page).to have_text("Bug")
        expect(page).to have_selector("[data-testid='my-snag-status']", text: "New")
      end
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Leaves other users' snags out of My Snags" do
      create(:snag, user: uno, summary: "Uno's snag")
      create(:snag, user: ulrika, summary: "Ulrika's snag")
      sign_in_as(uno)
      visit mine_snag_snags_path

      expect(rows.size).to eq(1)
      expect(page).to have_link("Uno's snag")
      expect(page).not_to have_text("Ulrika's snag")
    end

    it "Shows an admin only their own snags on My Snags" do
      create(:snag, user: uno, summary: "Uno's snag")
      sign_in_as(adam)
      visit mine_snag_snags_path

      expect(page).to have_selector("[data-testid='my-snags-empty']")
      expect(page).not_to have_text("Uno's snag")
    end

    it "Shows no Priority on My Snags" do
      create(:snag, user: uno, priority: :high)
      sign_in_as(uno)
      visit mine_snag_snags_path

      expect(rows.size).to eq(1)
      expect(page).not_to have_text("Priority")
      expect(page).not_to have_text("High")
    end
  end

  # 3) Alternative Paths ──────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Opens a snag from My Snags and goes Back to the list" do
      snag = create(:snag, user: charlie, summary: "Charlie's broken link")
      sign_in_as(charlie)
      visit mine_snag_snags_path

      click_link "Charlie's broken link"
      expect(page).to have_current_path(snag_snag_path(snag))
      expect(page).to have_selector("[data-testid='snag-details']")

      click_link "Back"
      expect(page).to have_current_path(mine_snag_snags_path)
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Shows an empty state with Report A Snag when the user has no snags" do
      sign_in_as(uno)
      visit mine_snag_snags_path

      within("[data-testid='my-snags-empty']") do
        expect(page).to have_text("You haven't reported any snags yet.")
        expect(page).to have_link("Report A Snag", href: new_snag_snag_path)
      end
      expect(page).not_to have_selector("[data-testid='my-snags-table']")
    end
  end
end
