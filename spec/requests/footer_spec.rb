# spec/requests/footer_spec.rb
require "rails_helper"

RSpec.describe "Footer", type: :request do
  let(:uno)  { create(:user) }
  let(:adam) { create(:user, :admin) }
  let(:sam)  { create(:user, :system_admin) }

  # 1) Happy Path ───────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "renders on a public page without authentication, with a real version and environment row" do
      get events_path

      expect(response.body).to include('data-testid="footer"')
      expect(response.body).to match(/v\d+\.\d+\.\d+/)
      expect(response.body).to include("Deployed Date:")
      expect(response.body).to include("Environment:")
      expect(response.body).to include("TEST")
    end

    it "Links a signed-in user to Report A Snag, carrying the page they're on" do
      sign_in_as(uno)
      get event_tracker_path

      link = Nokogiri::HTML(response.body).at_css("[data-testid='footer-report-snag']")
      expect(link.text.strip).to eq("Report A Snag")
      expect(link["href"]).to eq(new_snag_snag_path(from: event_tracker_path))
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Shows Gary no Report A Snag link" do
      get root_path

      expect(response.body).to include('data-testid="footer"')
      expect(response.body).not_to include('data-testid="footer-report-snag"')
    end

    it "Hides the link from someone whose Snag reporting is turned off" do
      create(:app_permission, user: uno, app_name: "snag", can_create: false)
      sign_in_as(uno)
      get root_path

      expect(response.body).to include('data-testid="footer"')
      expect(response.body).not_to include('data-testid="footer-report-snag"')
    end
  end

  # 3) Alternative Paths ──────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Shows the link to an admin too" do
      sign_in_as(adam)
      get root_path

      expect(response.body).to include('data-testid="footer-report-snag"')
    end

    it "Keeps the link for Sam even with Snag reporting turned off, as a sys admin passes app permissions" do
      create(:app_permission, user: sam, app_name: "snag", can_create: false)
      sign_in_as(sam)
      get root_path

      expect(response.body).to include('data-testid="footer-report-snag"')
    end

    it "Shows the link on a snag's own page, carrying that page" do
      snag = create(:snag, user: uno)
      sign_in_as(uno)
      get snag_snag_path(snag)

      link = Nokogiri::HTML(response.body).at_css("[data-testid='footer-report-snag']")
      expect(link["href"]).to eq(new_snag_snag_path(from: snag_snag_path(snag)))
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Leaves the link off the report form itself" do
      sign_in_as(uno)
      get new_snag_snag_path

      expect(response.body).to include('data-testid="snag-form"')
      expect(response.body).not_to include('data-testid="footer-report-snag"')
    end

    it "Leaves the link off the report form when it comes back with an error" do
      sign_in_as(uno)
      post snag_snags_path, params: { snag: { summary: "", description: "<div>x</div>", app: "recipes", kind: "bug" } }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.body).to include('data-testid="snag-form"')
      expect(response.body).not_to include('data-testid="footer-report-snag"')
    end
  end
end
