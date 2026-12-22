# spec/requests/settings_spec.rb
require "rails_helper"

RSpec.describe "Settings", type: :request do
  let(:uno) { create(:user, first_name: "Uno", last_name: "User") }

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Ends all of Uno's sessions on Delete Account, not only the current one" do
      uno.sessions.create!(user_agent: "Another device", ip_address: "127.0.0.2")
      sign_in_as(uno)
      expect(uno.sessions.count).to eq(2)

      delete settings_path
      expect(response).to redirect_to(root_path)
      expect(flash[:notice]).to eq("Your account has been suspended.")
      expect(uno.reload.status).to eq("suspended")
      expect(uno.sessions.count).to eq(0)
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Sends Gary to sign in on Delete Account, changing no one's status" do
      uno
      delete settings_path
      expect(response).to redirect_to(new_session_path)
      expect(uno.reload.status).to eq("active")
    end
  end
end
