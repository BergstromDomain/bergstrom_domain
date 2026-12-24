# spec/assets/action_group_styles_spec.rb
require "rails_helper"

# The buttons in an .action-group sit side by side (Snag #116): each button_to is its own block-level
# <form>, so without a flex row Approve and Reject stacked on a pending user's page.
RSpec.describe "Action group styles" do
  let(:css) { Rails.root.join("app/assets/stylesheets/application.css").read.gsub(%r{/\*.*?\*/}m, "") }
  let(:rule) { css[/^\.action-group\s*\{([^}]*)\}/m, 1].to_s }

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Lays out an action group's buttons in a row with a gap" do
      expect(rule).to include("display: flex")
      expect(rule).to match(/gap:/)
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Lets the buttons wrap on a narrow screen instead of overflowing" do
      expect(rule).to include("flex-wrap: wrap")
    end
  end
end
