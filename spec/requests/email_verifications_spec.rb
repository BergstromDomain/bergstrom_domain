# spec/requests/email_verifications_spec.rb
require "rails_helper"

# The public page the verification email's link opens (Sign-up Block 2).
RSpec.describe "Email Verifications", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:pat) { create(:user, first_name: "Pat", last_name: "Pending", status: "pending") }
  let(:sue) { create(:user, first_name: "Sue", last_name: "Suspended", status: "suspended") }
  let(:uno) { create(:user, first_name: "Uno", last_name: "User") }
  let(:sam) { create(:user, :system_admin, first_name: "Sam", last_name: "SysAdmin") }

  let(:invalid_message) { "This link is invalid or has expired." }

  let(:neutral_notice)  { "If an account with that address is waiting for verification, we've sent a new link." }

  def verify_link(user) = verify_email_path(token: user.generate_token_for(:email_verification))
  def resend_to(address) = post email_verification_path, params: { email_address: address }

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Verifies Pat's email and tells her a system admin will now review her request" do
      get verify_link(pat)
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Your email address is verified.")
      expect(response.body).to include("A system admin will now review your request.")
      expect(response.body).to include("verified-home-link")
      expect(response.body).not_to include("verified-sign-in-link")
      expect(pat.reload).to be_email_verified
    end

    it "Sends Pat a new link from the Resend page and answers on the Sign In page" do
      expect { resend_to(pat.email_address) }
        .to have_enqueued_mail(UserMailer, :verify_email).with(pat)
      expect(response).to redirect_to(new_session_path)
      expect(flash[:notice]).to eq(neutral_notice)
    end

    it "Emails Sam when Pat verifies her email" do
      sam
      expect { get verify_link(pat) }
        .to have_enqueued_mail(UserMailer, :new_sign_up).with(admin: sam, user: pat)
    end

    it "Shows the Resend page" do
      get new_email_verification_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Send Verification Email")
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Doesn't email the System Admins when Pat clicks her link a second time" do
      sam
      path = verify_link(pat)
      get path
      expect { get path }.not_to have_enqueued_mail(UserMailer, :new_sign_up)
    end

    it "Doesn't email the System Admins when an active or suspended user verifies" do
      sam
      expect { get verify_link(uno) }.not_to have_enqueued_mail(UserMailer, :new_sign_up)
      expect { get verify_link(sue) }.not_to have_enqueued_mail(UserMailer, :new_sign_up)
    end

    it "Sends nothing for an unknown address, with the same answer" do
      expect { resend_to("nobody@example.com") }.not_to have_enqueued_mail(UserMailer, :verify_email)
      expect(response).to redirect_to(new_session_path)
      expect(flash[:notice]).to eq(neutral_notice)
    end

    it "Sends nothing for an address that is already verified, with the same answer" do
      pat.update!(email_verified_at: Time.current)
      expect { resend_to(pat.email_address) }.not_to have_enqueued_mail(UserMailer, :verify_email)
      expect(response).to redirect_to(new_session_path)
      expect(flash[:notice]).to eq(neutral_notice)
    end

    it "Refuses a fourth resend within 15 minutes, sending nothing" do
      # The test cache counts nothing, so the store reports the fourth attempt directly.
      allow(EmailVerificationsController.cache_store).to receive(:increment).and_return(4)
      expect { resend_to(pat.email_address) }.not_to have_enqueued_mail(UserMailer, :verify_email)
      expect(response).to redirect_to(new_email_verification_path)
      expect(flash[:alert]).to eq("Too many requests. Try again in 15 minutes.")
    end

    it "Still opens the Resend page once the limit is reached" do
      allow(EmailVerificationsController.cache_store).to receive(:increment).and_return(4)
      get new_email_verification_path
      expect(response).to have_http_status(:ok)
    end

    it "Still sends the third resend within 15 minutes" do
      allow(EmailVerificationsController.cache_store).to receive(:increment).and_return(3)
      expect { resend_to(pat.email_address) }.to have_enqueued_mail(UserMailer, :verify_email).with(pat)
    end

    it "Refuses a tampered link, verifying nobody" do
      token = pat.generate_token_for(:email_verification)
      get verify_email_path(token: token.sub(/.\z/) { |c| c == "A" ? "B" : "A" })
      expect(response).to have_http_status(:not_found)
      expect(response.body).to include(invalid_message)
      expect(response.body).to include(new_email_verification_path)
      expect(pat.reload).not_to be_email_verified
    end

    it "Refuses a link older than 24 hours" do
      path = verify_link(pat)
      travel 24.hours + 1.minute
      get path
      expect(response).to have_http_status(:not_found)
      expect(response.body).to include(invalid_message)
      expect(pat.reload).not_to be_email_verified
    end

    it "Refuses a link sent to an address Uno has since changed" do
      path = verify_link(uno)
      uno.update!(email_address: "uno.new@example.com")
      get path
      expect(response).to have_http_status(:not_found)
      expect(response.body).to include(invalid_message)
      expect(uno.reload).not_to be_email_verified
    end
  end

  # 3) Alternative Paths ───────────────────────────────────────────────────────
  describe "Alternative Paths" do
    # Sam and Rita Root are active System Admins; Dan Daemon is suspended for this case.
    it "Emails every active System Admin once each, leaving out a suspended one" do
      sam
      rita = create(:user, :system_admin, first_name: "Rita", last_name: "Root")
      create(:user, :system_admin, first_name: "Dan", last_name: "Daemon", status: "suspended")

      expect { get verify_link(pat) }
        .to have_enqueued_mail(UserMailer, :new_sign_up).exactly(2).times
        .and have_enqueued_mail(UserMailer, :new_sign_up).with(admin: sam, user: pat)
        .and have_enqueued_mail(UserMailer, :new_sign_up).with(admin: rita, user: pat)
    end

    it "Resends to Sue Suspended while her address isn't verified" do
      expect { resend_to(sue.email_address) }.to have_enqueued_mail(UserMailer, :verify_email).with(sue)
    end

    it "Verifies Uno, who is active, and offers Sign In" do
      get verify_link(uno)
      expect(response.body).to include("Your email address is verified.")
      expect(response.body).to include("verified-sign-in-link")
      expect(response.body).not_to include("A system admin will now review your request.")
      expect(uno.reload).to be_email_verified
    end

    it "Verifies Sue's email without letting her sign in" do
      get verify_link(sue)
      expect(sue.reload).to be_email_verified
      expect(response.body).not_to include("A system admin will now review your request.")
      expect(response.body).not_to include("verified-sign-in-link")

      post session_path, params: { email_address: sue.email_address, password: "password123" }
      expect(flash[:alert]).to eq("Your account is suspended.")
    end

    it "Verifies Pat from her link while Uno is signed in, leaving Uno signed in" do
      post session_path, params: { email_address: uno.email_address, password: "password123" }
      get verify_link(pat)
      expect(pat.reload).to be_email_verified

      get settings_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Uno")
      expect(response.body).not_to include(pat.email_address)
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Verifies Pat without error when the only System Admin is suspended, and logs that nobody was told" do
      create(:user, :system_admin, first_name: "Sam", last_name: "SysAdmin", status: "suspended")
      allow(Rails.logger).to receive(:warn)
      expect { get verify_link(pat) }.not_to have_enqueued_mail(UserMailer, :new_sign_up)
      expect(pat.reload).to be_email_verified
      expect(Rails.logger).to have_received(:warn).with("new_sign_up: no active System Admin to tell about user #{pat.id}")
    end

    it "Matches the address in any case and with spaces" do
      expect { resend_to("  #{pat.email_address.upcase} ") }
        .to have_enqueued_mail(UserMailer, :verify_email).with(pat)
    end

    it "Answers a blank address with the same notice, sending nothing" do
      expect { resend_to("") }.not_to have_enqueued_mail(UserMailer, :verify_email)
      expect(response).to redirect_to(new_session_path)
      expect(flash[:notice]).to eq(neutral_notice)
    end

    it "Keeps an earlier link working after a resend to the same address" do
      first_link = verify_link(pat)
      resend_to(pat.email_address)
      get first_link
      expect(pat.reload).to be_email_verified
    end

    it "Says the email is already verified on a second click, keeping the first time" do
      path = verify_link(pat)
      get path
      first = pat.reload.email_verified_at
      travel 1.hour

      get path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Your email address was already verified.")
      expect(pat.reload.email_verified_at).to eq(first)
    end

    it "Accepts the link just inside 24 hours" do
      path = verify_link(pat)
      travel 23.hours + 59.minutes
      get path
      expect(pat.reload).to be_email_verified
    end

    it "Refuses the link of a user who has been rejected (removed) meanwhile" do
      path = verify_link(pat)
      pat.destroy!
      get path
      expect(response).to have_http_status(:not_found)
      expect(response.body).to include(invalid_message)
    end

    it "Doesn't route the development inbox outside development" do
      expect { Rails.application.routes.recognize_path("/letter_opener") }
        .to raise_error(ActionController::RoutingError)
    end
  end
end
