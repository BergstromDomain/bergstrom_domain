# spec/views/layouts/app_menu_spec.rb
require "rails_helper"

# A top bar app menu (Personal Apps, Professional Apps) only appears when it has apps to list (Snag #27):
# an empty category would otherwise show a button that opens an empty list.
RSpec.describe "layouts/_app_menu", type: :view do
  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Lists each app with its name and tag line" do
      render partial: "layouts/app_menu", locals: { label: "Personal Apps", testid: "top-nav-personal",
                                                    apps: AppCatalog.personal }
      expect(rendered).to include("top-nav-personal-menu")
      AppCatalog.personal.each { |app| expect(rendered).to include(ERB::Util.html_escape(app.brand), ERB::Util.html_escape(app.tagline)) }
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Renders nothing for a category with no apps" do
      render partial: "layouts/app_menu", locals: { label: "Professional Apps", testid: "top-nav-professional", apps: [] }
      expect(rendered.strip).to be_empty
    end
  end
end
