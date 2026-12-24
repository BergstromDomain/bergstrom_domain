# spec/assets/data_table_styles_spec.rb
require "rails_helper"

# Table headers are styled by one rule (Snag #5): a second `.data-table th` block further down
# application.css gave them a faint grey that beat the first block's darker text.
RSpec.describe "Data table styles" do
  let(:css) { Rails.root.join("app/assets/stylesheets/application.css").read.gsub(%r{/\*.*?\*/}m, "") }

  def blocks_for(selector)
    css.scan(/^#{Regexp.escape(selector)}\s*\{([^}]*)\}/m).flatten
  end

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Colours table headers with the secondary text colour" do
      expect(blocks_for(".data-table th").join).to include("color: var(--color-text-secondary)")
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Has only one rule for .data-table, its headers and its cells" do
      [ ".data-table", ".data-table th", ".data-table td" ].each do |selector|
        expect(blocks_for(selector).size).to eq(1), "#{selector} is styled by #{blocks_for(selector).size} blocks"
      end
    end
  end
end
