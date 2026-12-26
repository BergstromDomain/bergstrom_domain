# spec/requests/authentication_spec.rb
require "rails_helper"

# An open session only works while its user is active (Sign-up Block 1): a session belonging to a
# pending or suspended user is deleted on the next request.
RSpec.describe "Authentication", type: :request do
  let(:uno) { create(:user, first_name: "Uno", last_name: "User") }
  # Sue and Pat start active so they can sign in; each example then sets the status it tests.
  let(:sue) { create(:user, first_name: "Sue", last_name: "Suspended") }
  let(:pat) { create(:user, first_name: "Pat", last_name: "Pending") }

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Keeps Uno's open session working" do
      sign_in_as(uno)
      get settings_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("user-thumbnail-dropdown")
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Ends Sue's open session on her next request once she is suspended" do
      sign_in_as(sue)
      sue.update!(status: "suspended")

      get settings_path
      expect(response).to redirect_to(new_session_path)
      expect(flash[:alert]).to eq("Your account is suspended.")
      expect(sue.sessions.count).to eq(0)
      expect(cookies[:session_id]).to be_blank
    end

    it "Ends Pat's open session on her next request once she is pending" do
      sign_in_as(pat)
      pat.update!(status: "pending")

      get settings_path
      expect(response).to redirect_to(new_session_path)
      expect(flash[:alert]).to eq("Please verify your email address first. Use Resend verification email below if you need a new link.")
      expect(pat.sessions.count).to eq(0)
      expect(cookies[:session_id]).to be_blank
    end

    # Snag #121: a session made while Pat was already pending (sign-in would never make one, so it is
    # made directly and its signed cookie set the way the app signs it).
    it "Ends a session that belonged to Pat while she was already pending" do
      pending_pat = create(:user, first_name: "Pat", last_name: "Pending", status: "pending")
      session = pending_pat.sessions.create!(user_agent: "Pat's device", ip_address: "127.0.0.4")
      jar = ActionDispatch::Request.new(Rails.application.env_config.deep_dup).cookie_jar
      jar.signed[:session_id] = session.id
      cookies[:session_id] = jar[:session_id]

      get settings_path
      expect(response).to redirect_to(new_session_path)
      expect(flash[:alert]).to eq("Please verify your email address first. Use Resend verification email below if you need a new link.")
      expect(pending_pat.sessions.count).to eq(0)
      expect(cookies[:session_id]).to be_blank
    end
  end

  # 3) Alternative Paths ───────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Lets Sue sign in and reach her settings again once she is reactivated" do
      sign_in_as(sue)
      sue.update!(status: "suspended")
      get settings_path
      expect(response).to redirect_to(new_session_path)

      sue.update!(status: "active")
      sign_in_as(sue)
      get settings_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("user-thumbnail-dropdown")
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Shows Sue a public page signed out once she is suspended, telling her why and ending her session" do
      sign_in_as(sue)
      sue.update!(status: "suspended")

      get root_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Sign In")
      expect(response.body).not_to include("user-thumbnail-dropdown")
      expect(response.body).to include("Your account is suspended.")
      expect(sue.sessions.count).to eq(0)
      expect(cookies[:session_id]).to be_blank
    end

    it "Doesn't carry the message on to Sue's next page" do
      sign_in_as(sue)
      sue.update!(status: "suspended")
      get root_path

      get root_path
      expect(response.body).not_to include("Your account is suspended.")
    end
  end
end
