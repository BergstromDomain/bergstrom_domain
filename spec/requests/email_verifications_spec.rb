# spec/requests/email_verifications_spec.rb
require "rails_helper"

# The public page the verification email's link opens (Sign-up Block 2).
RSpec.describe "Email Verifications", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:pat) { create(:user, first_name: "Pat", last_name: "Pending", status: "pending") }
  let(:sue) { create(:user, first_name: "Sue", last_name: "Suspended", status: "suspended") }
  let(:uno) { create(:user, first_name: "Uno", last_name: "User") }

  let(:invalid_message) { "This link is invalid or has expired." }

  def verify_link(user) = verify_email_path(token: user.generate_token_for(:email_verification))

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
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Refuses a tampered link, verifying nobody" do
      token = pat.generate_token_for(:email_verification)
      get verify_email_path(token: token.sub(/.\z/) { |c| c == "A" ? "B" : "A" })
      expect(response).to have_http_status(:not_found)
      expect(response.body).to include(invalid_message)
      expect(response.body).to include("Ask a system admin for help")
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
