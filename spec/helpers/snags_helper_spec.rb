# spec/helpers/snags_helper_spec.rb
require "rails_helper"

# The count line above All Snags and My Snags (Snag #115).
RSpec.describe SnagsHelper, type: :helper do
  def pagy_for(count, page: 1)
    Pagy::Offset.new(count: count, page: page, limit: Snag::PER_PAGE)
  end

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Counts the open snags when no filter is chosen" do
      expect(helper.snag_count_text(pagy_for(6), list: :open)).to eq("6 open snags")
    end

    it "Shows the range when there is more than one page" do
      expect(helper.snag_count_text(pagy_for(30, page: 2), list: :open)).to eq("Showing 26–30 of 30 open snags")
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Counts zero snags without a range" do
      expect(helper.snag_count_text(pagy_for(0), list: :open)).to eq("0 open snags")
    end
  end

  # 3) Alternative Paths ───────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Says nothing about filters for My Snags" do
      expect(helper.snag_count_text(pagy_for(3), list: :mine)).to eq("3 snags")
    end

    it "Counts matches when a filter is chosen" do
      expect(helper.snag_count_text(pagy_for(40), list: :filtered)).to eq("Showing 1–25 of 40 snags matching these filters")
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Uses the singular for one snag" do
      expect(helper.snag_count_text(pagy_for(1), list: :mine)).to eq("1 snag")
      expect(helper.snag_count_text(pagy_for(1), list: :filtered)).to eq("1 snag matching these filters")
    end
  end
end
