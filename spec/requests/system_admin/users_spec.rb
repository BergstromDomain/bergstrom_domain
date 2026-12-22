# spec/requests/system_admin/users_spec.rb
require "rails_helper"

RSpec.describe "Users", type: :request do
  let!(:active_user) { create(:user, status: "active") }
  let!(:pat)         { create(:user, status: "pending") }
  let(:sam)          { create(:user, :system_admin) }

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Approves Pat once her email is verified, and emails her" do
      pat.verify_email!
      sign_in_as(sam)
      expect { post approve_system_admin_user_path(pat) }.to have_enqueued_mail(UserMailer, :approved).with(pat)
      expect(response).to redirect_to(system_admin_user_path(pat))
      expect(flash[:notice]).to eq("#{pat.first_name} #{pat.last_name} has been approved.")
      expect(pat.reload).to be_active
    end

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
    it "Refuses to approve Pat while her email isn't verified, changing nothing and sending nothing" do
      sign_in_as(sam)
      expect { post approve_system_admin_user_path(pat) }.not_to have_enqueued_mail(UserMailer, :approved)
      expect(response).to redirect_to(system_admin_user_path(pat))
      expect(flash[:alert]).to eq("#{pat.first_name} #{pat.last_name}'s email address isn't verified yet, so the request can't be approved.")
      expect(pat.reload).to be_pending
    end

    # Every User Management action, for every persona who isn't a System Admin. Pat has verified her
    # email so approve would otherwise work; Sue is suspended so reactivate would.
    context "when the person isn't a System Admin" do
      let!(:sue)    { create(:user, first_name: "Sue", last_name: "Suspended", status: "suspended") }
      let!(:ulrika) { create(:user, first_name: "Ulrika", last_name: "User") }

      before do
        pat.verify_email!
        ulrika.sessions.create!(user_agent: "Ulrika's device", ip_address: "127.0.0.2")
      end

      def requests
        {
          "list"       => -> { get system_admin_users_path },
          "user page"  => -> { get system_admin_user_path(pat) },
          "approve"    => -> { post approve_system_admin_user_path(pat) },
          "reject"     => -> { post reject_system_admin_user_path(pat) },
          "suspend"    => -> { post suspend_system_admin_user_path(ulrika) },
          "reactivate" => -> { post reactivate_system_admin_user_path(sue) },
          "role"       => -> { patch role_system_admin_user_path(ulrika), params: { role: "admin" } }
        }
      end

      def expect_nothing_changed
        expect(pat.reload).to be_pending
        expect(ulrika.reload).to have_attributes(status: "active", role: "app_user")
        expect(ulrika.sessions.count).to eq(1)
        expect(sue.reload).to be_suspended
      end

      ACTIONS = %w[list user\ page approve reject suspend reactivate role].freeze

      it "Covers every User Management action in the table" do
        expect(requests.keys).to eq(ACTIONS)
      end

      ACTIONS.each do |action|
        it "Sends Gary to sign in on #{action}, changing nothing" do
          expect { instance_exec(&requests.fetch(action)) }.not_to have_enqueued_mail(UserMailer)
          expect(response).to redirect_to(new_session_path)
          expect_nothing_changed
        end

        { "Uno User" => [ :user ], "Charlie Content Creator" => [ :user, :content_creator ],
          "Adam Admin" => [ :user, :admin ] }.each do |persona, factory|
          it "Refuses #{persona} on #{action}, changing nothing" do
            first, last = persona.split(" ", 2)
            sign_in_as(create(*factory, first_name: first, last_name: last))
            expect { instance_exec(&requests.fetch(action)) }.not_to have_enqueued_mail(UserMailer)
            expect(response).to redirect_to(root_path)
            expect(flash[:alert]).to eq("You are not authorised to access that page.")
            expect_nothing_changed
          end
        end
      end
    end
  end

  # 3) Alternative Paths ───────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Reactivates Sue Suspended, letting her sign in again" do
      sue = create(:user, first_name: "Sue", last_name: "Suspended", status: "suspended")
      sign_in_as(sam)
      post reactivate_system_admin_user_path(sue)
      expect(response).to redirect_to(system_admin_user_path(sue))
      expect(sue.reload).to be_active
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Won't reactivate Pat, who is pending and unverified: Approve is the only way in" do
      sign_in_as(sam)
      post reactivate_system_admin_user_path(pat)
      expect(response).to redirect_to(system_admin_user_path(pat))
      expect(flash[:alert]).to eq("Only a suspended account can be reactivated.")
      expect(pat.reload).to be_pending
    end

    it "Won't approve Sue Suspended, even with a verified email, and sends nothing" do
      sue = create(:user, first_name: "Sue", last_name: "Suspended", status: "suspended", email_verified_at: Time.current)
      sign_in_as(sam)
      expect { post approve_system_admin_user_path(sue) }.not_to have_enqueued_mail(UserMailer, :approved)
      expect(response).to redirect_to(system_admin_user_path(sue))
      expect(flash[:alert]).to eq("Only a pending sign-up request can be approved.")
      expect(sue.reload).to be_suspended
    end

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
