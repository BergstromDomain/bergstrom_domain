# spec/requests/health_check_spec.rb
require "rails_helper"

# /up is what the deploy proxy polls before it sends traffic to a new version (Snag #23,
# go-live item I9). It must answer 200 without a sign-in, from Rails' own health check.
RSpec.describe "Health check", type: :request do
  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Answers 200 on /up for Gary Guest, from Rails' health check page" do
      get "/up"
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("background-color: green")
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Routes only GET: a POST to /up isn't a route" do
      expect { Rails.application.routes.recognize_path("/up", method: :post) }
        .to raise_error(ActionController::RoutingError)
    end
  end

  # 3) Alternative Paths ───────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Answers 200 on /up for a signed-in Uno User too" do
      uno = create(:user, first_name: "Uno", last_name: "User")
      sign_in_as(uno)
      get "/up"
      expect(response).to have_http_status(:ok)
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
