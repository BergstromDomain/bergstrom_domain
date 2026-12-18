# spec/requests/tab_icon_spec.rb
require "rails_helper"

# The browser tab icon: every page links public/icon.svg (the Mountain Stream
# logo) with a 512x512 PNG fallback for browsers without SVG icons.
RSpec.describe "Tab icon", type: :request do
  let(:uno)       { create(:user) }
  let(:logo_path) { Rails.root.join("app/assets/images/logo/mountain-stream.svg") }

  def icon_links
    Nokogiri::HTML(response.body).css("head link[rel='icon']").map { |l| [ l["type"], l["href"] ] }
  end

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Links the SVG tab icon and its PNG fallback on every kind of page" do
      [ root_path, dossier_path, cookbook_path ].each do |path|
        get path
        expect(response).to have_http_status(:ok)
        expect(icon_links).to contain_exactly(%w[image/svg+xml /icon.svg], %w[image/png /icon.png]), path
      end
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "No longer serves the placeholder red circle" do
      expect(Rails.root.join("public/icon.svg").read).not_to include("<circle")
    end
  end

  # 3) Alternative Paths ──────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Links the same icon for 'Uno User', signed in" do
      sign_in_as(uno)
      get root_path
      expect(response.body).to include("data-testid=\"user-thumbnail-dropdown\"")
      expect(icon_links).to contain_exactly(%w[image/svg+xml /icon.svg], %w[image/png /icon.png])
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Serves the logo itself as the SVG tab icon" do
      expect(Rails.root.join("public/icon.svg").read).to eq(logo_path.read)
    end

    it "Has a 512x512 PNG fallback" do
      png = Rails.root.join("public/icon.png").binread
      expect(png[0, 8]).to eq("\x89PNG\r\n\x1A\n".b)
      expect(png[16, 8].unpack("N2")).to eq([ 512, 512 ])
    end
  end
end
