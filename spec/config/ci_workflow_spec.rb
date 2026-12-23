# spec/config/ci_workflow_spec.rb
require "rails_helper"

# The data guard runs in CI too: the pre-commit hook can be skipped with --no-verify (Sign-up Block 5).
RSpec.describe "CI workflow" do
  let(:workflow) { YAML.safe_load(Rails.root.join(".github/workflows/ci.yml").read, aliases: true) }

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Runs the data guard over the whole repo on every pull request" do
      steps = workflow.dig("jobs", "data_guard", "steps").to_a
      expect(steps.map { |step| step["run"] }).to include(".claude/hooks/data-guard.sh scan")
      triggers = workflow["on"] || workflow[true]
      expect(triggers).to include("pull_request")
      expect(triggers.dig("push", "branches")).to include("main")
      expect(workflow.dig("jobs", "data_guard")).not_to have_key("if")
    end
  end
end
