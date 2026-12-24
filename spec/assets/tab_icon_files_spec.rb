# spec/assets/tab_icon_files_spec.rb
require "rails_helper"

# The tab icon files in public/ (moved from spec/requests/tab_icon_spec.rb, Snag #41): icon.svg is the
# Mountain Stream logo, and icon.png is its 512x512 fallback. Whether the PNG shows the logo isn't
# checked (Snag #39, Won't Do: a pixel comparison would be brittle for a cosmetic file).
RSpec.describe "Tab icon files" do
  let(:svg) { Rails.root.join("public/icon.svg") }
  let(:png) { Rails.root.join("public/icon.png") }
  let(:logo_path) { Rails.root.join("app/assets/images/logo/mountain-stream.svg") }

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Serves the logo itself as the SVG tab icon" do
      expect(svg.read).to eq(logo_path.read)
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Has no SVG icon that is empty or isn't an SVG" do
      expect(svg.read).to start_with("<svg").or start_with("<?xml")
      expect(svg.size).to be > 100
    end
  end

  # 3) Alternative Paths ──────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Has a PNG fallback for browsers without SVG icons" do
      expect(png.binread[0, 8]).to eq("\x89PNG\r\n\x1A\n".b)
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Has a 512x512 PNG fallback" do
      expect(png.binread[16, 8].unpack("N2")).to eq([ 512, 512 ])
    end
  end
end
