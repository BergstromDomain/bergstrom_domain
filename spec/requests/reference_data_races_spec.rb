# spec/requests/reference_data_races_spec.rb
require "rails_helper"

# Two admins saving the same name at the same moment: the second gets the form back with "Name has
# already been taken", as if the validation had caught it, instead of a 500 (Snag #150). The race is
# staged by letting every uniqueness validation pass, so the insert reaches the unique index.
RSpec.describe "Reference data saved at the same moment", type: :request do
  let(:adam) { create(:user, :admin) }

  before do
    sign_in_as(adam)
    allow_any_instance_of(ActiveRecord::Validations::UniquenessValidator).to receive(:validate_each)
  end

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Saves Adam Admin's new cuisine as usual when nobody else took the name" do
      expect {
        post cuisines_path, params: { cuisine: { name: "Lao", description: "Sticky rice.", flag: "🇱🇦" } }
      }.to change(Cuisine, :count).by(1)

      expect(response).to redirect_to(cuisine_path(Cuisine.find_by!(name: "Lao")))
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Shows Adam Admin \"Name has already been taken\" when another admin saved \"thai\" a moment before his \"Thai\"" do
      create(:cuisine, name: "thai")

      expect {
        post cuisines_path, params: { cuisine: { name: "Thai", description: "Rice and herbs.", flag: "🇹🇭" } }
      }.not_to change(Cuisine, :count)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.body).to include("Name has already been taken")
    end
  end

  # 3) Alternative Paths ───────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Shows Adam Admin the error on Edit when he renames a cuisine to a name another admin just took" do
      create(:cuisine, name: "thai")
      lao = create(:cuisine, name: "Lao")

      patch cuisine_path(lao), params: { cuisine: { name: "THAI" } }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.body).to include("Name has already been taken")
      expect(lao.reload.name).to eq("Lao")
    end

    it "Shows Adam Admin \"Title has already been taken\" on New Guide Page when another admin just saved the same title" do
      create(:guide_page, title: "Getting Started")

      expect {
        post guide_pages_path, params: { guide_page: { title: "getting started", app_section: "core", body: "Welcome." } }
      }.not_to change(GuidePage, :count)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.body).to include("Title has already been taken")
    end

    it "Shows Adam Admin the error on Dossier's Add An Industry, through the shared reference-data controller" do
      create(:dossier_industry, name: "Retail")

      expect {
        post dossier_industries_path, params: { dossier_industry: { name: "retail" } }
      }.not_to change(Dossier::Industry, :count)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.body).to include("Name has already been taken")
    end
  end
end
