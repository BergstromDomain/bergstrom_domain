# spec/config/test_results_dashboard_spec.rb
#
# The Grafana test dashboard (grafana/dashboards/test_results_dashboard.json) groups the specs by their
# app label, the technical name (lib/rspec_metrics/app_mapper.rb). The panels show brands: a query that
# renames Event_Tracker to Occasions must also rename Recipes to Cookbook (Snag #159); Dossier, Docket
# and Snag are their own brands. The JSON is imported into Grafana Cloud by hand.
require "rails_helper"

RSpec.describe "Test results dashboard" do
  let(:dashboard) { JSON.parse(Rails.root.join("grafana/dashboards/test_results_dashboard.json").read) }

  def exprs(node)
    case node
    when Hash then node.flat_map { |key, value| key == "expr" && value.is_a?(String) ? [ value ] : exprs(value) }
    when Array then node.flat_map { |value| exprs(value) }
    else []
    end
  end

  def renamed(expr) = expr.scan(/"app",\s*"(\w+)",\s*"app",\s*"(\w+)"/).to_h { |brand, name| [ name, brand ] }

  let(:brand_queries) { exprs(dashboard).select { |expr| expr.include?("Event_Tracker") } }

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Renames Recipes to Cookbook wherever Event_Tracker becomes Occasions" do
      brand_queries.each do |expr|
        expect(renamed(expr)).to include("Event_Tracker" => "Occasions", "Blog_Posts" => "Chronicle",
          "Recipes" => "Cookbook")
      end
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Has queries that rename apps, so the check above can't pass on none" do
      expect(brand_queries.size).to be >= 2
    end

    it "Keeps each renaming query's brackets balanced" do
      brand_queries.each do |expr|
        expect(expr.count("(")).to eq(expr.count(")")), expr
      end
    end
  end
end
