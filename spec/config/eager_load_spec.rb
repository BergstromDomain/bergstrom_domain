# spec/config/eager_load_spec.rb
require "rails_helper"

# Production loads every app file at boot (eager_load). Test-only code in lib/ (the RSpec metrics
# formatter) must stay out of that, or the app can't start without RSpec: found when the production
# image was first built (2026-12-23). The suite can't boot without RSpec (test and development both
# bundle it), so these read what production would eager-load instead.
RSpec.describe "Eager loading" do
  # Zeitwerk keeps its ignore list in a private reader; if an upgrade renames it, only this line breaks.
  let(:ignored) { Rails.autoloaders.main.send(:ignored_paths).map(&:to_s) }
  let(:lib_files) { Dir[Rails.root.join("lib/**/*.rb")] }

  def needs_rspec?(path) = File.read(path).match?(/\bRSpec\b/)

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Keeps lib/rspec_metrics out of autoloading" do
      expect(ignored).to include(Rails.root.join("lib/rspec_metrics").to_s)
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Eager-loads no lib/ file that needs RSpec, which production doesn't have" do
      # The check really finds the file that crashed production, before the ignore list is applied.
      expect(lib_files.select { |path| needs_rspec?(path) }).to include(Rails.root.join("lib/rspec_metrics/formatter.rb").to_s)

      loaded = lib_files.reject { |path| ignored.any? { |dir| path.start_with?("#{dir}/") } }
      needing_rspec = loaded.select { |path| needs_rspec?(path) }
      expect(needing_rspec).to be_empty, "Eager-loaded but need RSpec: #{needing_rspec.join(', ')}"
    end
  end
end
