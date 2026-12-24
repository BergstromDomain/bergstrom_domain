# spec/features/layouts/top_nav_user_picture_spec.rb
require "rails_helper"

# The top bar's user menu shows the signed-in user's own picture (Snag #149), the one they set in User
# Settings, and the generic user icon when they haven't set one.
RSpec.describe "Top nav user picture", type: :feature do
  let(:charlie) { create(:user, :content_creator, :with_profile_image) }
  let(:uno)     { create(:user) }

  let(:button) { find("[data-testid='user-thumbnail-button']") }

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Shows Charlie's own picture on the user menu button" do
      sign_in_as(charlie)
      visit root_path

      expect(button).to have_css("img.top-nav__avatar[src*='#{charlie.profile_image.filename}']")
      expect(button).to have_no_css("svg.top-nav__user-icon")
    end
  end

  # 3) Alternative Paths ───────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Shows the generic user icon for Uno, who has no picture" do
      sign_in_as(uno)
      visit root_path

      expect(button).to have_css("svg.top-nav__user-icon")
      expect(button).to have_no_css("img.top-nav__avatar")
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Keeps the button's name for screen readers, with the picture marked decorative" do
      sign_in_as(charlie)
      visit root_path

      expect(button["aria-label"]).to eq("User Thumbnail")
      expect(button.find("img.top-nav__avatar")["alt"]).to eq("")
    end
  end
end
