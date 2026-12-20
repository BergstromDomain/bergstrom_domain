# spec/features/snag/comment_snag_spec.rb
require "rails_helper"

# Snag Block 4: comments between the reporter and the admins, under the snag's details (Snag_App.md,
# TEST DESIGN Block 4). Comments on a snag are never deleted (Q-B7, Option B).
RSpec.describe "Comment On A Snag", type: :feature do
  let(:uno)  { create(:user, first_name: "Uno", last_name: "User") }
  let(:adam) { create(:user, :admin, first_name: "Adam", last_name: "Admin") }
  let(:snag) { create(:snag, user: uno, status: :in_progress) }

  # Trix is driven through its own API (see spec/features/snag/report_snag_spec.rb).
  def set_trix(selector, text)
    field = find(selector, visible: true, wait: 10)
    page.execute_script(<<~JS, field["id"], text)
      const editor = document.getElementById(arguments[0]).editor
      editor.setSelectedRange([0, editor.getDocument().toString().length])
      editor.insertString(arguments[1])
    JS
    expect(page).to have_field(field["input"], type: :hidden, with: /#{Regexp.escape(text)}/, wait: 10)
  end

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Posts a comment on their own snag and sees it with their name", js: true do
      sign_in_and_settle(uno)
      visit snag_snag_path(snag)

      set_trix("[data-testid='comments-panel'] [data-testid='comment-body-field']", "It happens on my phone too.")
      js_click("comment-submit-top")

      expect(page).to have_selector("[data-testid='comments-count']", text: "1 comment in 1 thread", wait: 10)
      expect(page).to have_current_path(snag_snag_path(snag))
      within("[data-testid='comments-panel'] .comments-list") do
        expect(page).to have_selector("[data-testid='comment-author']", text: "Uno User")
        expect(page).to have_selector("[data-testid='comment-body']", text: "It happens on my phone too.")
      end
    end

    it "Shows the reporter the admin's reply under their comment" do
      unos = create(:comment, commentable: snag, user: uno, body: "It happens on my phone too.")
      create(:comment, commentable: snag, user: adam, parent: unos, body: "Which phone is it?")

      sign_in_as(uno)
      visit snag_snag_path(snag)

      expect(page).to have_selector("[data-testid='comments-count']", text: "2 comments in 1 thread")
      within("[data-testid='comment-#{unos.id}'] + [data-testid^='reply-']") do
        expect(page).to have_selector("[data-testid='comment-author']", text: "Adam Admin")
        expect(page).to have_selector("[data-testid='comment-body']", text: "Which phone is it?")
      end
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Shows no Delete button on a snag's comments, even to an admin" do
      comment = create(:comment, commentable: snag, user: uno, body: "Please keep this.")

      sign_in_as(adam)
      visit snag_snag_path(snag)

      expect(page).to have_selector("[data-testid='comment-#{comment.id}']")
      expect(page).not_to have_selector("[data-testid='delete-comment-#{comment.id}']")
    end
  end

  # 3) Alternative Paths ──────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Sends a reply on a snag to the snag's comments" do
      thread = create(:comment, commentable: snag, user: adam, body: "Which phone is it?")

      sign_in_as(uno)
      visit snag_snag_path(snag)

      expect(page).to have_selector(
        "[data-testid='reply-toggle-#{thread.id}'] form[action='#{snag_snag_comments_path(snag)}']", visible: :all
      )
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Shows an empty comments panel with the comment box on a snag with none" do
      sign_in_as(uno)
      visit snag_snag_path(snag)

      within("[data-testid='comments-panel']") do
        expect(page).to have_selector("[data-testid='comments-count']", text: "0 comments in 0 threads")
        expect(page).to have_button("Post")
        expect(page).not_to have_selector("[data-testid^='comment-'][class~='comment']")
      end
    end
  end
end
