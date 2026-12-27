# spec/features/settings/delete_account_confirm_spec.rb
#
# Delete Account asks in the Confirm Dialog before it suspends the account. Until group 13 the button had
# turbo: false next to turbo_confirm, so Turbo never asked and one click suspended the account
# (BergstromDomain_Defect_Confirm_Skipped.md).
require "rails_helper"

RSpec.describe "Delete Account confirmation", type: :feature, js: true do
  let!(:uno) { create(:user, first_name: "Uno", last_name: "User") }

  def open_delete_account_dialog
    sign_in_and_settle(uno)
    visit settings_path
    find("[data-testid='confirm-dialog'][data-ready='true']", visible: :all, wait: 10)
    js_click("settings-delete-button")
    expect(page).to have_css("[data-testid='confirm-dialog'][open]", visible: :all, wait: 10)
    expect(page).to have_css("[data-testid='confirm-dialog']", visible: :all,
      text: "This will suspend your account. Are you sure?")
  end

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Suspends Uno's account and signs Uno out when Delete Account is confirmed" do
      open_delete_account_dialog

      js_click("confirm-dialog-confirm")

      expect(page).to have_current_path(root_path)
      expect(page).to have_css("[data-testid='flash-notice']", text: "Your account has been suspended.")
      expect(page).to have_no_css("[data-testid='user-thumbnail-dropdown']")
      expect(uno.reload).to be_suspended
      expect(uno.sessions).to be_empty
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Keeps Uno's account when Delete Account is cancelled" do
      open_delete_account_dialog

      js_click("confirm-dialog-cancel")

      expect(page).to have_no_css("[data-testid='confirm-dialog'][open]", visible: :all)
      expect(page).to have_current_path(settings_path)
      expect(page).to have_css("[data-testid='user-thumbnail-dropdown']")
      expect(uno.reload).to be_active
      expect(uno.sessions).not_to be_empty
    end
  end
end
