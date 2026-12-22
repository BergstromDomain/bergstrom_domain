# spec/features/system_admin/user_actions_spec.rb
require "rails_helper"

RSpec.describe "User Actions", type: :feature do
  let!(:sam)             { create(:user, :system_admin) }
  # Pat has verified her email, so Approve is available (Sign-up Block 4).
  let!(:pending_user)    { create(:user, first_name: "Pat",  status: "pending", email_verified_at: Time.current) }
  let!(:active_user)     { create(:user, first_name: "Alex", status: "active") }
  let!(:suspended_user)  { create(:user, first_name: "Sue",  status: "suspended") }

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Approves a pending user" do
      sign_in_as sam
      visit system_admin_user_path(pending_user)

      click_button "Approve"

      expect(page).to have_current_path(system_admin_user_path(pending_user))
      expect(page).to have_css("[data-testid='flash-notice']")
      expect(pending_user.reload.status).to eq("active")
    end

    it "Sends an approval email" do
      sign_in_as sam
      visit system_admin_user_path(pending_user)

      expect {
        click_button "Approve"
      }.to have_enqueued_mail(UserMailer, :approved)
    end

    it "Rejects a pending user and removes the record" do
      sign_in_as sam
      visit system_admin_user_path(pending_user)

      expect { click_button "Reject" }.to change(User, :count).by(-1)

      expect(page).to have_current_path(system_admin_users_path)
      expect(page).to have_css("[data-testid='flash-notice']")
    end

    it "Suspends an active user" do
      sign_in_as sam
      visit system_admin_user_path(active_user)

      click_button "Suspend"

      expect(page).to have_current_path(system_admin_user_path(active_user))
      expect(active_user.reload.status).to eq("suspended")
    end

    it "Ends all of the suspended user's sessions, on every device" do
      2.times { |i| active_user.sessions.create!(user_agent: "Device #{i}", ip_address: "127.0.0.#{i + 2}") }
      sign_in_as sam
      visit system_admin_user_path(active_user)

      click_button "Suspend"

      expect(page).to have_css("[data-testid='flash-notice']", text: "has been suspended.")
      expect(active_user.sessions.count).to eq(0)
    end

    it "Sends a suspension email" do
      sign_in_as sam
      visit system_admin_user_path(active_user)

      expect {
        click_button "Suspend"
      }.to have_enqueued_mail(UserMailer, :suspended)
    end

    it "Reactivates a suspended user" do
      sign_in_as sam
      visit system_admin_user_path(suspended_user)

      click_button "Reactivate"

      expect(page).to have_current_path(system_admin_user_path(suspended_user))
      expect(suspended_user.reload.status).to eq("active")
    end

    it "Changes a user's role" do
      sign_in_as sam
      visit system_admin_user_path(active_user)

      select "Content creator", from: "role"
      click_button "Update Role"

      expect(page).to have_css("[data-testid='flash-notice']")
      expect(active_user.reload.role).to eq("content_creator")
    end
  end

  # 2) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Leaves other users' sessions alone when one user is suspended" do
      ulrika = create(:user, first_name: "Ulrika", last_name: "User")
      ulrika.sessions.create!(user_agent: "Ulrika's device", ip_address: "127.0.0.9")
      sign_in_as sam
      visit system_admin_user_path(active_user)

      click_button "Suspend"

      expect(page).to have_css("[data-testid='flash-notice']", text: "has been suspended.")
      expect(ulrika.sessions.count).to eq(1)
    end

    it "Does not show a Suspend button for the signed-in system admin" do
      sign_in_as sam
      visit system_admin_user_path(sam)

      expect(page).not_to have_css("[data-testid='suspend-button']")
    end
  end
end
