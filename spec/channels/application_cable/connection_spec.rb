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

  # 3) Alternative Paths ──────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Connects Sue again once she has been reactivated" do
      expect { connect_with_session_of(sue) }.to have_rejected_connection
      sue.update!(status: "active")
      connect_with_session_of(sue)
      expect(connection.current_user).to eq(sue)
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Rejects a signed cookie for a session that has since been deleted" do
      session = uno.sessions.create!(user_agent: "Browser", ip_address: "127.0.0.1")
      cookies.signed[:session_id] = session.id
      session.destroy!
      expect { connect "/cable" }.to have_rejected_connection
    end
  end
end
