# spec/channels/application_cable/connection_spec.rb
require "rails_helper"

# Action Cable trusts the same session cookie as the web pages, so it needs the same rule:
# only an active user's session connects (Sign-up Block 1).
RSpec.describe ApplicationCable::Connection, type: :channel do
  let(:uno) { create(:user, first_name: "Uno", last_name: "User") }
  let(:sue) { create(:user, first_name: "Sue", last_name: "Suspended", status: "suspended") }
  let(:pat) { create(:user, first_name: "Pat", last_name: "Pending", status: "pending") }

  def connect_with_session_of(user)
    cookies.signed[:session_id] = user.sessions.create!(user_agent: "Browser", ip_address: "127.0.0.1").id
    connect "/cable"
  end

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Connects Uno with his session cookie" do
      connect_with_session_of(uno)
      expect(connection.current_user).to eq(uno)
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Rejects Sue Suspended's session" do
      expect { connect_with_session_of(sue) }.to have_rejected_connection
    end

    it "Rejects Pat Pending's session" do
      expect { connect_with_session_of(pat) }.to have_rejected_connection
    end

    it "Rejects Gary Guest, who has no session cookie" do
      expect { connect "/cable" }.to have_rejected_connection
    end
  end
end
