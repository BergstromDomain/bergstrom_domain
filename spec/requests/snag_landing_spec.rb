# spec/requests/snag_landing_spec.rb
#
# The public Snag landing page for someone whose account isn't active (Snag #90). Sign-in never makes a
# session for Pat Pending or Sue Suspended, so each session is made directly, its signed cookie set the way
# the app signs it (as in spec/requests/authentication_spec.rb). They get the guest's view and the session ends.
require "rails_helper"

RSpec.describe "Snag landing page", type: :request do
  def open_session_for(user)
    session = user.sessions.create!(user_agent: "Old device", ip_address: "127.0.0.9")
    jar = ActionDispatch::Request.new(Rails.application.env_config.deep_dup).cookie_jar
    jar.signed[:session_id] = session.id
    cookies[:session_id] = jar[:session_id]
  end

  def landing = Nokogiri::HTML(response.body)

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    # The contrast with Pat and Sue below: the same kind of open session, on an active account, is kept.
    it "Keeps Uno's open session and shows Uno the Report A Snag button" do
      uno = create(:user, first_name: "Uno", last_name: "User")
      open_session_for(uno)

      get snag_path

      expect(landing.at_css("[data-testid='snag-landing-report']")).to be_present
      expect(uno.sessions.count).to eq(1)
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    {
      "Pat Pending" => { first_name: "Pat", last_name: "Pending", status: "pending" },
      "Sue Suspended" => { first_name: "Sue", last_name: "Suspended", status: "suspended" }
    }.each do |persona, attrs|
      it "Shows #{persona} with an open session the guest's view and ends the session" do
        user = create(:user, **attrs)
        open_session_for(user)

        get snag_path

        expect(response).to have_http_status(:ok)
        actions = landing.at_css("[data-testid='snag-landing-actions']")
        expect(actions.text).to include("Sign In To Report A Snag")
        expect(landing.at_css("[data-testid='snag-landing-report']")).to be_nil
        expect(landing.at_css("[data-testid='left-nav-actions-h2']")).to be_nil
        expect(user.sessions.count).to eq(0)
      end
    end
  end
end
