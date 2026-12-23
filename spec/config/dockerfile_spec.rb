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
  end
end
