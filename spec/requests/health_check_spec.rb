# spec/requests/health_check_spec.rb
require "rails_helper"

# /up is what the deploy proxy polls before it sends traffic to a new version (Snag #23,
# go-live item I9). It must answer without a sign-in, and never redirect.
RSpec.describe "Health check", type: :request do
  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Answers 200 on /up for Gary Guest, without a sign-in" do
      get "/up"
      expect(response).to have_http_status(:ok)
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Doesn't redirect /up to the sign-in page" do
      get "/up"
      expect(response).not_to be_redirect
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Routes /up to Rails' health check under the rails_health_check name" do
      expect(rails_health_check_path).to eq("/up")
      expect(Rails.application.routes.recognize_path("/up")).to include(controller: "rails/health", action: "show")
    end
  end
end
