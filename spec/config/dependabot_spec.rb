# spec/config/dependabot_spec.rb
require "rails_helper"

# Dependabot's weekly gem group takes only minor and patch updates; a major version comes as its own
# PR, so it can be looked at with the code change it needs (PR #195 bundled commonmarker 3 and
# ferrum 1.0 with ten small updates, and the whole group failed).
RSpec.describe "Dependabot configuration" do
  let(:config) { YAML.safe_load(Rails.root.join(".github/dependabot.yml").read) }
  let(:bundler) { config["updates"].find { |update| update["package-ecosystem"] == "bundler" } }

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Groups only minor and patch gem updates" do
      expect(bundler.dig("groups", "ruby-gems", "update-types")).to contain_exactly("minor", "patch")
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Doesn't ignore major gem updates: they still come, one PR each" do
      ignored_majors = bundler.fetch("ignore", []).select { |rule| rule.fetch("update-types", []).any? { _1.include?("major") } }
      expect(ignored_majors).to be_empty
    end
  end

  # 3) Alternative Paths ───────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Keeps the commit prefix that commit-lint needs" do
      expect(bundler.dig("commit-message", "prefix")).to eq("Main: build:")
    end
  end
end
