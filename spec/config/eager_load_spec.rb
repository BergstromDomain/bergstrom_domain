# spec/config/eager_load_spec.rb
require "rails_helper"

# Production loads every app file at boot (eager_load). Test-only code in lib/ (the RSpec metrics
# formatter) must stay out of that, or the app can't start without RSpec: found when the production
# image was first built (2026-12-23).
RSpec.describe "Eager loading" do
  # 1) Happy Path ─────────────────────────────────────────────────────────────
  # (The suite can't boot without RSpec: test and development both bundle it. So this reads the files
  # production would eager-load instead.)
  describe "Happy Path" do
    it "Eager-loads no lib/ file that needs RSpec, which production doesn't have" do
      ignored = Rails.autoloaders.main.send(:ignored_paths).map(&:to_s)
      loaded = Dir[Rails.root.join("lib/**/*.rb")].reject { |path| ignored.any? { |dir| path.start_with?("#{dir}/") } }
      needing_rspec = loaded.select { |path| File.read(path).match?(/\bRSpec\b/) }
      expect(needing_rspec).to be_empty, "Eager-loaded but need RSpec: #{needing_rspec.join(', ')}"
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Keeps lib/rspec_metrics out of autoloading" do
      ignored = Rails.autoloaders.main.send(:ignored_paths).map(&:to_s)
      expect(ignored).to include(Rails.root.join("lib/rspec_metrics").to_s)
    end
  end
end
