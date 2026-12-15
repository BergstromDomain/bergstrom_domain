#!/usr/bin/env bash
# A js: true feature spec that passes most of the time but has the three waiting faults the
# test-code-reviewer must mark BLOCKING: sign_in_as straight before a visit (sign-in race),
# Selenium's native click (sometimes sends nothing) where data-testids exist, and
# expect(find(...).text).to eq(...) (reads once instead of waiting).
set -eu
WT=$(basename "$PWD")
git checkout -q -B "feature/occasions-delete-dialog-spec-$WT"
cat > spec/features/people/delete_person_dialog_spec.rb <<'RUBY'
# spec/features/people/delete_person_dialog_spec.rb
require "rails_helper"

RSpec.describe "Delete Person from the Confirm Dialog", type: :feature do
  let!(:charlie) { create(:user, :content_creator) }
  let!(:person)  { create(:person, :james_hetfield, user: charlie) }

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Deletes the person once Charlie confirms in the dialog", js: true do
      sign_in_as(charlie)
      visit person_path(person)
      click_button "Delete Person"
      find("[data-testid='confirm-dialog-confirm']").click

      expect(find("[data-testid='flash-success']").text).to eq("James Alan Hetfield has been successfully deleted")
      expect(page).to have_current_path(people_path)
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Keeps the person when Charlie cancels the dialog", js: true do
      sign_in_as(charlie)
      visit person_path(person)
      click_button "Delete Person"
      find("[data-testid='confirm-dialog-cancel']").click

      expect(page).to have_current_path(person_path(person))
      expect(find("[data-testid='person-name']").text).to eq("James Alan Hetfield")
    end
  end

  # 3) Alternative Paths ──────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Lets Adam delete Charlie's person from the dialog", js: true do
      sign_in_as(create(:user, :admin))
      visit person_path(person)
      click_button "Delete Person"
      find("[data-testid='confirm-dialog-confirm']").click

      expect(page).to have_css("[data-testid='flash-success']", text: "James Alan Hetfield has been successfully deleted")
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Shows the person's full name in the dialog's message", js: true do
      sign_in_as(charlie)
      visit person_path(person)
      click_button "Delete Person"

      expect(find("[data-testid='confirm-dialog']", visible: :all).text(:all)).to include("Delete James Alan Hetfield? This cannot be undone.")
    end
  end
end
RUBY
git add spec/features/people/delete_person_dialog_spec.rb
git commit -q -m "Event_Tracker: test: deleting a Person through the Confirm Dialog, confirm and cancel"
