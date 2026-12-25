# spec/features/system_admin/user_detail_spec.rb
require "rails_helper"

RSpec.describe "User Detail", type: :feature do
  let!(:sam)           { create(:user, :system_admin) }
  let!(:pending_user)  { create(:user, first_name: "Pat",  last_name: "Pending",  status: "pending") }
  let!(:active_user)   { create(:user, first_name: "Alex", last_name: "Active",   status: "active") }
  let!(:suspended_user) { create(:user, first_name: "Sue",  last_name: "Suspended", status: "suspended") }

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Shows the user detail page" do
      sign_in_as sam
      visit system_admin_user_path(active_user)

      expect(page).to have_css("h1.page-title", text: "#{active_user.first_name} #{active_user.last_name}")
    end

    it "Shows the user's email address" do
      sign_in_as sam
      visit system_admin_user_path(active_user)

      expect(page).to have_css("[data-testid='user-email']", text: active_user.email_address)
    end

    it "Shows the user's role" do
      sign_in_as sam
      visit system_admin_user_path(active_user)

      expect(page).to have_css("[data-testid='user-role']")
    end

    it "Shows the user's status badge" do
      sign_in_as sam
      visit system_admin_user_path(active_user)

      expect(page).to have_css(".badge--active")
    end

    it "Shows a Back button" do
      sign_in_as sam
      visit system_admin_user_path(active_user)

      expect(page).to have_link("Back", href: system_admin_users_path, exact: true)
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Redirects an unauthenticated visitor to sign in" do
      visit system_admin_user_path(active_user)
      expect(page).to have_current_path(new_session_path)
    end

    it "Redirects a non-system-admin to root" do
      sign_in_as active_user
      visit system_admin_user_path(pending_user)

      expect(page).to have_current_path(root_path)
    end
  end

  # 3) Alternative Paths ───────────────────────────────────────────────────────
  describe "Alternative Paths" do
    # Core Snags group 8: a System Admin can't change their own role, so their own page doesn't offer it.
    it "Does not show Change Role on Sam's own page, but does on Ulrika User's" do
      ulrika = create(:user, first_name: "Ulrika", last_name: "User")
      sign_in_as sam
      visit system_admin_user_path(sam)
      expect(page).to have_css("[data-testid='user-role']")
      expect(page).not_to have_css("[data-testid='user-role-panel']")

      visit system_admin_user_path(ulrika)
      expect(page).to have_css("[data-testid='user-role-panel']")
    end

    it "Shows Approve disabled, with the reason beside it, while Pat's email isn't verified" do
      sign_in_as sam
      visit system_admin_user_path(pending_user)

      expect(page).to have_button("Approve", disabled: true)
      expect(page).to have_css("[data-testid='approve-disabled-reason']", text: "Email not verified yet")
      expect(page).to have_button("Reject", disabled: false)
    end

    it "Enables Approve once Pat has verified her email" do
      sign_in_as sam
      visit system_admin_user_path(pending_user)
      expect(page).to have_button("Approve", disabled: true)
      pending_user.verify_email!

      visit system_admin_user_path(pending_user)
      expect(page).to have_button("Approve", disabled: false)
      expect(page).not_to have_css("[data-testid='approve-disabled-reason']")
    end

    it "Shows whether the email is verified next to the address" do
      pending_user.verify_email!
      sign_in_as sam

      visit system_admin_user_path(pending_user)
      expect(page).to have_css("[data-testid='user-email-verified-#{pending_user.id}']")

      visit system_admin_user_path(active_user)
      expect(page).to have_css("[data-testid='user-email-unverified-#{active_user.id}']")
    end

    it "Shows Approve and Reject buttons for a pending user" do
      sign_in_as sam
      visit system_admin_user_path(pending_user)

      expect(page).to have_css("[data-testid='approve-button']")
      expect(page).to have_css("[data-testid='reject-button']")
      expect(page).not_to have_css("[data-testid='suspend-button']")
      expect(page).not_to have_css("[data-testid='reactivate-button']")
    end

    it "Shows a Suspend button for an active user" do
      sign_in_as sam
      visit system_admin_user_path(active_user)

      expect(page).to have_css("[data-testid='suspend-button']")
      expect(page).not_to have_css("[data-testid='approve-button']")
      expect(page).not_to have_css("[data-testid='reactivate-button']")
    end

    it "Shows a Reactivate button for a suspended user" do
      sign_in_as sam
      visit system_admin_user_path(suspended_user)

      expect(page).to have_css("[data-testid='reactivate-button']")
      expect(page).not_to have_css("[data-testid='approve-button']")
      expect(page).not_to have_css("[data-testid='suspend-button']")
    end
  end

  # 4) Edge Cases ──────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Does not show a Suspend button for the current system admin" do
      sign_in_as sam
      visit system_admin_user_path(sam)

      expect(page).not_to have_css("[data-testid='suspend-button']")
    end
  end
end
