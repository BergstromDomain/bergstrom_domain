# spec/requests/tab_icon_spec.rb
require "rails_helper"

# The browser tab icon: every page links public/icon.svg (the Mountain Stream
# logo) with a 512x512 PNG fallback for browsers without SVG icons. The files
# themselves are checked in spec/assets/tab_icon_files_spec.rb.
RSpec.describe "Tab icon", type: :request do
  let(:uno)       { create(:user) }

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
    it "Links no icon that public/ doesn't serve" do
      get root_path
      expect(icon_links).not_to be_empty
      missing = icon_links.map(&:last).reject { |href| Rails.root.join("public", href.delete_prefix("/")).file? }
      expect(missing).to be_empty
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
    it "Links the icon on a page that refuses Gary Guest, after the redirect to sign in" do
      get new_blog_post_path
      expect(response).to redirect_to(new_session_path)
      follow_redirect!
      expect(icon_links).to contain_exactly(%w[image/svg+xml /icon.svg], %w[image/png /icon.png])
    end
  end
end
