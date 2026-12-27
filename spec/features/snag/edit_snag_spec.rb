# spec/features/snag/edit_snag_spec.rb
require "rails_helper"

# Snag Block 2: the reporter edits their own snag while it's New (Snag_App.md, Q-P1 and TEST DESIGN Block 2).
RSpec.describe "Edit A Snag", type: :feature do
  let(:uno)  { create(:user) }
  let(:adam) { create(:user, :admin) }
  let(:snag) { create(:snag, user: uno, app: "recipes", kind: :bug) }

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Edits their own New snag and lands on its page with a toast", js: true do
      sign_in_and_settle(uno)
      visit snag_snag_path(snag)
      js_click("snag-edit")
      expect(page).to have_selector("h1.page-title", text: "Edit Snag ##{snag.id}", wait: 10)

      # Snag #185: in a busy run fill_in's clear and keystrokes didn't all reach the field (it ended as
      # "The Save button does nothingng a recipe loses the ph"; the page rendered once, nothing replaced it).
      # Replacing a non-empty field is set through the DOM, as set_trix does for Trix, sending the input and
      # change events fill_in would. Nothing on the form listens to Summary today; the real check is the
      # rendered summary after Save, below.
      field = find_field("Summary")
      page.execute_script(<<~JS, field, "Saving a recipe loses the photo")
        arguments[0].value = arguments[1]
        arguments[0].dispatchEvent(new Event("input", { bubbles: true }))
        arguments[0].dispatchEvent(new Event("change", { bubbles: true }))
      JS
      expect(page).to have_field("Summary", with: "Saving a recipe loses the photo")
      set_trix("[data-testid='snag-description-field']", "The photo disappears after I press Save.")
      select "Dossier", from: "App"
      select "Other", from: "Type"
      js_click("snag-update")

      expect(page).to have_selector("[data-testid='flash-success']",
                                    text: "Snag ##{snag.id} has been successfully updated", wait: 10)
      expect(page).to have_current_path(snag_snag_path(snag))
      within("[data-testid='snag-details']") do
        expect(page).to have_selector("[data-testid='snag-summary']", text: "Saving a recipe loses the photo")
        expect(page).to have_text("The photo disappears after I press Save.")
        expect(page).to have_selector("[data-testid='snag-app']", text: "Dossier")
        expect(page).to have_selector("[data-testid='snag-kind']", text: "Other")
      end
    end

    it "Lets an admin set a snag's Status, Priority and Fixed In, landing on its page with a toast" do
      sign_in_as(adam)
      visit snag_snag_path(snag)
      click_link "Edit"

      select "In Progress", from: "Status"
      select "High", from: "Priority"
      fill_in "Fixed In", with: "PR #183"
      click_button "Update Snag"

      expect(page).to have_current_path(snag_snag_path(snag))
      expect(page).to have_selector("[data-testid='flash-success']", text: "Snag ##{snag.id} has been successfully updated")
      expect(page).to have_selector("[data-testid='snag-status']", text: "In Progress")
      expect(page).to have_selector("[data-testid='snag-priority']", text: "High")
      expect(page).to have_selector("[data-testid='snag-fixed-in']", text: "PR #183")
    end

    it "Shows the Edit button on the reporter's New snag" do
      sign_in_as(uno)
      visit snag_snag_path(snag)
      expect(page).to have_link("Edit", href: edit_snag_snag_path(snag))
      expect(page).not_to have_selector("[data-testid='snag-edit-locked']")
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Hides the Edit button once the snag isn't New, says why and points to the comments" do
      snag.update!(status: :done)
      sign_in_as(uno)
      visit snag_snag_path(snag)

      expect(page).to have_selector("[data-testid='snag-details']")
      expect(page).not_to have_link("Edit")
      expect(page).to have_selector("[data-testid='snag-edit-locked']", text: "You can change a snag only while it's New. Add a comment below instead.")
    end

    it "Doesn't show the reporter Fixed In on their snag's page" do
      snag.update!(status: :done, fixed_in: "PR-XYZ")
      sign_in_as(uno)
      visit snag_snag_path(snag)

      expect(page).to have_selector("[data-testid='snag-status']", text: "Done")
      expect(page).not_to have_text("Fixed In")
      expect(page).not_to have_text("PR-XYZ")
      expect(page).not_to have_selector("[data-testid='snag-fixed-in']")
    end
  end

  # 3) Alternative Paths ──────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Leaves the snag as it was when the reporter goes Back from Edit" do
      sign_in_as(uno)
      visit edit_snag_snag_path(snag)
      fill_in "Summary", with: "Not saved"
      click_link "Back"

      expect(page).to have_current_path(snag_snag_path(snag))
      expect(page).to have_selector("[data-testid='snag-summary']", text: "The Save button does nothing")
      expect(snag.reload.summary).to eq("The Save button does nothing")
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Shows an admin the Edit button on someone else's In Progress snag, without the reporter's note" do
      snag.update!(status: :in_progress)
      sign_in_as(adam)
      visit snag_snag_path(snag)

      expect(page).to have_selector("[data-testid='snag-details']")
      expect(page).to have_link("Edit", href: edit_snag_snag_path(snag))
      expect(page).not_to have_selector("[data-testid='snag-edit-locked']")
    end
  end
end
