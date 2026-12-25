# spec/features/system_admin/user_actions_spec.rb
require "rails_helper"

# What Sam sees and clicks in User Management. The refused cases (other personas, Gary, acting on
# yourself, unknown roles) are request specs in spec/requests/system_admin/users_spec.rb, so this
# file has no Negative or Alternative section.
RSpec.describe "User Actions", type: :feature do
  let!(:sam) { create(:user, :system_admin, first_name: "Sam", last_name: "SysAdmin") }
  # Pat has verified her email, so Approve is available (Sign-up Block 4).
  let!(:pat)  { create(:user, first_name: "Pat", last_name: "Pending", status: "pending", email_verified_at: Time.current) }
  let!(:uno)  { create(:user, first_name: "Uno", last_name: "User") }
  let!(:sue)  { create(:user, first_name: "Sue", last_name: "Suspended", status: "suspended") }

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Approves Pat Pending" do
      sign_in_as sam
      visit system_admin_user_path(pat)

      click_button "Approve"

      expect(page).to have_current_path(system_admin_user_path(pat))
      expect(page).to have_css("[data-testid='flash-notice']")
      expect(pat.reload.status).to eq("active")
    end

    it "Sends Pat an approval email" do
      sign_in_as sam
      visit system_admin_user_path(pat)

      expect {
        click_button "Approve"
      }.to have_enqueued_mail(UserMailer, :approved)
    end

    it "Rejects Pat Pending and removes her record" do
      sign_in_as sam
      visit system_admin_user_path(pat)

      expect { click_button "Reject" }.to change(User, :count).by(-1)

      expect(page).to have_current_path(system_admin_users_path)
      expect(page).to have_css("[data-testid='flash-notice']")
    end

    it "Suspends Uno User" do
      sign_in_as sam
      visit system_admin_user_path(uno)

      click_button "Suspend"

      expect(page).to have_current_path(system_admin_user_path(uno))
      expect(uno.reload.status).to eq("suspended")
    end

    it "Ends all of Uno's sessions when he is suspended, on every device" do
      2.times { |i| uno.sessions.create!(user_agent: "Device #{i}", ip_address: "127.0.0.#{i + 2}") }
      sign_in_as sam
      visit system_admin_user_path(uno)

      click_button "Suspend"

      expect(page).to have_css("[data-testid='flash-notice']", text: "has been suspended.")
      expect(uno.sessions.count).to eq(0)
    end

    it "Sends Uno a suspension email" do
      sign_in_as sam
      visit system_admin_user_path(uno)

      expect {
        click_button "Suspend"
      }.to have_enqueued_mail(UserMailer, :suspended)
    end

    it "Reactivates Sue Suspended" do
      sign_in_as sam
      visit system_admin_user_path(sue)

      click_button "Reactivate"

      expect(page).to have_current_path(system_admin_user_path(sue))
      expect(sue.reload.status).to eq("active")
    end

    it "Changes Uno's role" do
      sign_in_as sam
      visit system_admin_user_path(uno)

      select "Content creator", from: "role"
      click_button "Update Role"

      expect(page).to have_css("[data-testid='flash-notice']")
      expect(uno.reload.role).to eq("content_creator")
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Leaves Ulrika's session alone when Uno is suspended" do
      ulrika = create(:user, first_name: "Ulrika", last_name: "User")
      ulrika.sessions.create!(user_agent: "Ulrika's device", ip_address: "127.0.0.9")
      sign_in_as sam
      visit system_admin_user_path(uno)

      click_button "Suspend"

      expect(page).to have_css("[data-testid='flash-notice']", text: "has been suspended.")
      expect(ulrika.sessions.count).to eq(1)
    end

    it "Does not show Sam a Suspend button on his own page" do
      sign_in_as sam
      visit system_admin_user_path(sam)

      expect(page).not_to have_css("[data-testid='suspend-button']")
    end
  end
end
