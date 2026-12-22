# spec/requests/system_admin/users_spec.rb
require "rails_helper"

RSpec.describe "Users", type: :request do
  let!(:active_user) { create(:user, status: "active") }
  let!(:pat)         { create(:user, status: "pending") }
  let(:sam)          { create(:user, :system_admin) }

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Rejects a pending user who has reported nothing, removing them and emailing them" do
      sign_in_as(sam)
      expect { post reject_system_admin_user_path(pat) }
        .to change(User, :count).by(-1)
        .and have_enqueued_mail(UserMailer, :rejected)
        .with(email_address: pat.email_address, first_name: pat.first_name)
      expect(response).to redirect_to(system_admin_users_path)
      expect(flash[:notice]).to eq("Registration rejected and user removed.")
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Refuses Gary's POST to suspend, leaving the user active and signed in" do
      active_user.sessions.create!(user_agent: "Their device", ip_address: "127.0.0.2")
      post suspend_system_admin_user_path(active_user)
      expect(response).to redirect_to(new_session_path)
      expect(active_user.reload.status).to eq("active")
      expect(active_user.sessions.count).to eq(1)
    end

    it "Refuses Adam Admin's POST to suspend, leaving the user active and signed in" do
      adam = create(:user, :admin, first_name: "Adam", last_name: "Admin")
      active_user.sessions.create!(user_agent: "Their device", ip_address: "127.0.0.2")
      sign_in_as(adam)
      post suspend_system_admin_user_path(active_user)
      expect(response).to redirect_to(root_path)
      expect(active_user.reload.status).to eq("active")
      expect(active_user.sessions.count).to eq(1)
    end

    it "Redirects a non-system-admin POST to approve" do
      post approve_system_admin_user_path(pat)
      expect(response).to redirect_to(new_session_path)
    end

    it "Redirects Gary's POST to reject, keeping the user" do
      post reject_system_admin_user_path(pat)
      expect(response).to redirect_to(new_session_path)
      expect(User.exists?(pat.id)).to be true
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Won't reject a pending user who has reported a snag: keeps them as they were and sends no email" do
      create(:snag, user: pat)
      sign_in_as(sam)

      expect { post reject_system_admin_user_path(pat) }.not_to have_enqueued_mail(UserMailer, :rejected)
      expect(pat.reload.status).to eq("pending")
      expect(Snag.where(user: pat).count).to eq(1)
      expect(response).to redirect_to(system_admin_user_path(pat))
      expect(flash[:alert]).to eq("#{pat.first_name} #{pat.last_name} has reported snags, so they can't be removed. Suspend them instead.")
    end
  end
end
