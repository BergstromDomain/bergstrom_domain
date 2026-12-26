# spec/config/ci_workflow_spec.rb
require "rails_helper"

# The data guard runs in CI too: the pre-commit hook can be skipped with --no-verify (Sign-up Block 5).
RSpec.describe "CI workflow" do
  let(:workflow) { YAML.safe_load(Rails.root.join(".github/workflows/ci.yml").read, aliases: true) }

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Runs the data guard over the whole repo" do
      steps = workflow.dig("jobs", "data_guard", "steps").to_a
      expect(steps.map { |step| step["run"] }).to include(".claude/hooks/data-guard.sh scan")
    end

    # The scan reads image metadata with ImageMagick's identify (Snag #137).
    it "Installs ImageMagick before the scan" do
      runs = workflow.dig("jobs", "data_guard", "steps").to_a.map { |step| step["run"].to_s }
      install = runs.index { |run| run.include?("apt-get install") && run.include?("imagemagick") }
      scan = runs.index(".claude/hooks/data-guard.sh scan")
      expect(install).to be_present
      expect(install).to be < scan
    end

    it "Runs it on every pull request and every push to main, with no condition" do
      triggers = workflow["on"] || workflow[true]
      expect(triggers).to include("pull_request")
      expect(triggers.dig("push", "branches")).to include("main")
      expect(workflow.dig("jobs", "data_guard")).not_to have_key("if")
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Doesn't let a find pass: the job isn't set to carry on after an error" do
      job = workflow.dig("jobs", "data_guard")
      expect(job).not_to have_key("continue-on-error")
      expect(job["steps"].none? { |step| step["continue-on-error"] }).to be(true)
    end
  end
end
