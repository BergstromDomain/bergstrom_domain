# spec/config/dockerfile_spec.rb
require "rails_helper"

# The production image must contain what the app shells out to (Snag #24, go-live item I10): headless
# Chromium for the PDF exports (PdfRenderingService, through Ferrum) and fonts for the text in them.
RSpec.describe "Dockerfile" do
  let(:dockerfile) { Rails.root.join("Dockerfile").read }
  # The final image is built FROM base, so the runtime packages belong in the base stage.
  let(:base_stage) { dockerfile[/^FROM \S+ AS base$.*?(?=^FROM )/m] }
  let(:base_packages) { base_stage[/apt-get install[^&]*/].split }

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Installs Chromium in the stage the running app is built from" do
      expect(base_packages).to include("chromium")
    end

    it "Installs fonts, so PDF text (Swedish letters included) doesn't come out as boxes" do
      expect(base_packages).to include("fonts-dejavu-core")
    end

    it "Tells the PDF renderer where Chromium is and that the container needs --no-sandbox" do
      expect(base_stage).to match(%r{BROWSER_PATH="/usr/bin/chromium"})
      expect(base_stage).to match(/PDF_BROWSER_NO_SANDBOX="1"/)
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Doesn't install Node, which only the removed Grover gem needed" do
      installed = dockerfile.scan(/apt-get install[^&]*/).join(" ").split
      expect(installed).not_to include("nodejs", "npm")
    end

    # Snag #160: with only development left out, every gem in the :test and :development, :test groups
    # (Capybara, Selenium, RSpec, FactoryBot, Bullet...) went into the production image.
    it "Leaves the development and test gems out of the image" do
      without = base_stage[/BUNDLE_WITHOUT="([^"]*)"/, 1].to_s.split(/[:\s]/)
      expect(without).to include("development", "test")
    end

    # RequiredCredentials.check! skips the Postmark token check only for exactly SECRET_KEY_BASE_DUMMY=1
    # (Snag #152), so the asset build must keep that value or the image build stops on the check.
    it "Builds the assets with SECRET_KEY_BASE_DUMMY=1, the one value the credentials check lets through" do
      expect(dockerfile).to match(/SECRET_KEY_BASE_DUMMY=1 \S*rails assets:precompile/)
    end

    it "Puts no gem the app needs in production in the groups it leaves out" do
      gemfile = Rails.root.join("Gemfile").read
      left_out = gemfile.scan(/^group ([^\n]+) do\n(.*?)^end/m).select { |groups, _| groups.scan(/:(\w+)/).flatten.all? { %w[development test].include?(_1) } }
      gems = left_out.flat_map { |_, body| body.scan(/^\s*gem "([^"]+)"/).flatten }
      expect(gems).not_to be_empty
      expect(gems & %w[rails pg puma solid_queue solid_cache solid_cable postmark-rails ferrum bootsnap]).to be_empty
    end
  end
end
