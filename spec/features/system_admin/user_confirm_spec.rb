# spec/features/system_admin/user_confirm_spec.rb
#
# Reject and Suspend on a user's page ask in the Confirm Dialog first. Until group 13 both buttons had
# turbo: false next to turbo_confirm, so Turbo never asked and one click rejected (deleted) or suspended
# the user (BergstromDomain_Defect_Confirm_Skipped.md).
require "rails_helper"

RSpec.describe "User Management confirmations", type: :feature, js: true do
  let!(:sam) { create(:user, :system_admin, first_name: "Sam", last_name: "SysAdmin") }
  let!(:uno) { create(:user, first_name: "Uno", last_name: "User") }
  let!(:pat) { create(:user, :pending, first_name: "Pat", last_name: "Pending") }

  def open_dialog(user, button, message)
    sign_in_and_settle(sam)
    visit system_admin_user_path(user)
    find("[data-testid='confirm-dialog'][data-ready='true']", visible: :all, wait: 10)
    js_click(button)
    expect(page).to have_css("[data-testid='confirm-dialog'][open]", visible: :all, wait: 10)
    expect(page).to have_css("[data-testid='confirm-dialog']", visible: :all, text: message)
  end

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Suspends Uno and ends Uno's sessions when Sam confirms Suspend" do
      uno.sessions.create!
      open_dialog(uno, "suspend-button", "Suspend Uno User?")

      js_click("confirm-dialog-confirm")

      expect(page).to have_css("[data-testid='flash-notice']", text: "Uno User has been suspended.")
      expect(page).to have_current_path(system_admin_user_path(uno))
      expect(page).to have_css("[data-testid='user-status']", text: /suspended/i)
      expect(uno.reload).to be_suspended
      expect(uno.sessions).to be_empty
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Keeps Pat's registration when Sam cancels Reject" do
      open_dialog(pat, "reject-button", "Reject and permanently delete this registration?")

      js_click("confirm-dialog-cancel")

      expect(page).to have_no_css("[data-testid='confirm-dialog'][open]", visible: :all)
      expect(page).to have_current_path(system_admin_user_path(pat))
      expect(User.find_by(id: pat.id)).to be_pending
    end

    it "Keeps Uno active when Sam cancels Suspend" do
      open_dialog(uno, "suspend-button", "Suspend Uno User?")

      js_click("confirm-dialog-cancel")

      expect(page).to have_no_css("[data-testid='confirm-dialog'][open]", visible: :all)
      expect(page).to have_current_path(system_admin_user_path(uno))
      expect(uno.reload).to be_active
    end
  end

  # 3) Alternative Paths ──────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Removes Pat's registration when Sam confirms Reject" do
      open_dialog(pat, "reject-button", "Reject and permanently delete this registration?")

      js_click("confirm-dialog-confirm")

      expect(page).to have_css("[data-testid='flash-notice']", text: "Registration rejected and user removed.")
      expect(page).to have_current_path(system_admin_users_path)
      expect(User.exists?(pat.id)).to be false
    end
  end
end
