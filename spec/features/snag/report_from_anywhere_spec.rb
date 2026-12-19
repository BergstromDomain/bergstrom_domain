# spec/features/snag/report_from_anywhere_spec.rb
require "rails_helper"

# Snag Block 5: "Report A Snag" in the footer of every page opens the report form with the page's app chosen,
# and the snag keeps the page it came from (Snag_App.md, Q-B1 and TEST DESIGN Block 5).
RSpec.describe "Report A Snag From Anywhere", type: :feature do
  let(:uno)     { create(:user) }
  let(:charlie) { create(:user, :content_creator) }
  let(:adam)    { create(:user, :admin) }

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Opens the report form from a recipe with Cookbook chosen and the page named" do
      recipe = create(:recipe, user: charlie)
      sign_in_as(charlie)
      visit recipe_path(recipe)

      within("[data-testid='footer']") { click_link "Report A Snag" }

      expect(page).to have_selector("[data-testid='snag-form']")
      expect(page).to have_select("App", selected: "Cookbook")
      expect(page).to have_selector("[data-testid='snag-reported-from']", text: "Reported from #{recipe_path(recipe)}")
    end

    context "when the snag has a Page" do
      let(:snag) { create(:snag, user: uno, page_url: "/recipes/pasta") }

      it "Shows it to the reporter as a link" do
        sign_in_as(uno)
        visit snag_snag_path(snag)

        expect(page).to have_link("/recipes/pasta", href: "/recipes/pasta")
      end

      it "Shows it to an admin as a link" do
        sign_in_as(adam)
        visit snag_snag_path(snag)

        expect(page).to have_link("/recipes/pasta", href: "/recipes/pasta")
      end
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Shows a dash for Page when the snag has none" do
      snag = create(:snag, user: uno)
      sign_in_as(uno)
      visit snag_snag_path(snag)

      expect(page).to have_selector("[data-testid='snag-page']", exact_text: "—")
    end
  end
end
