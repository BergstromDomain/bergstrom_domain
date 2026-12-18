# spec/requests/system_admin/users_spec.rb
require "rails_helper"

RSpec.describe "Users", type: :request do
  let!(:active_user)  { create(:user, status: "active") }
  let!(:pending_user) { create(:user, status: "pending") }

  # 2) Negative Path ────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Redirects a non-system-admin POST to approve" do
      post approve_system_admin_user_path(pending_user)
      expect(response).to redirect_to(new_session_path)
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    let(:sam) { create(:user, :system_admin) }

    it "Rejects a pending user who has reported nothing, removing them" do
      sign_in_as(sam)
      expect { post reject_system_admin_user_path(pending_user) }
        .to change(User, :count).by(-1)
        .and have_enqueued_mail(UserMailer, :rejected)
        .with(email_address: pending_user.email_address, first_name: pending_user.first_name)
      expect(response).to redirect_to(system_admin_users_path)
    end

    it "Won't reject a pending user who has reported a snag: keeps them and sends no email" do
      create(:snag, user: pending_user)
      sign_in_as(sam)

      expect { post reject_system_admin_user_path(pending_user) }.not_to have_enqueued_mail(UserMailer, :rejected)
        .with(email_address: pending_user.email_address, first_name: pending_user.first_name)
      expect(User.exists?(pending_user.id)).to be true
      expect(response).to redirect_to(system_admin_user_path(pending_user))
      expect(flash[:alert]).to eq("#{pending_user.first_name} #{pending_user.last_name} has reported snags, so they can't be removed. Suspend them instead.")
    end
  end
end
