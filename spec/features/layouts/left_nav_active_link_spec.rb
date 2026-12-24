# spec/features/layouts/left_nav_active_link_spec.rb
require "rails_helper"

# The left nav shows which page you're on (Snag #7). Cookbook's Browse By Cuisine, Filter and Find By
# Ingredients pages share one controller, so the active link follows the page, not the controller.
RSpec.describe "Left nav active link", type: :feature do
  let(:uno)     { create(:user) }
  let(:charlie) { create(:user, :content_creator, first_name: "Charlie", last_name: "Content") }

  def active_links
    all("[data-testid='left-nav'] .left-nav-link--active").map { |link| link.text.strip }
  end

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Marks only the link to the page you're on" do
      visit filter_recipes_path
      expect(active_links).to eq([ "Filter Recipes" ])
      expect(page).to have_css("[data-testid='left-nav'] a[aria-current='page']", count: 1)
    end
  end

  # 3) Alternative Paths ───────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Moves the mark between pages that share a controller" do
      visit find_by_ingredients_recipes_path
      expect(active_links.size).to eq(1)
      expect(active_links.first).to match(/Ingredients/)

      visit browse_by_cuisine_recipes_path
      expect(active_links.size).to eq(1)
      expect(active_links.first).to match(/Cuisine/)
    end

    it "Marks the app's landing page link on the landing page" do
      visit event_tracker_path
      expect(page).to have_css("[data-testid='left-nav'] a.left-nav-link--active[href='#{event_tracker_path}']")
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Marks nothing on a page the left nav doesn't link to" do
      recipe = create(:recipe, :published, user: charlie, classification: :unrestricted)
      visit recipe_path(recipe)
      expect(page).to have_current_path(recipe_path(recipe))
      expect(active_links).to be_empty
    end

    it "Marks My Published Recipes only, not plain Filter Recipes, when its filter is on" do
      sign_in_as(charlie)
      visit filter_recipes_path(chef_id: charlie.id, published: "published")
      expect(active_links).to eq([ "My Published Recipes" ])
    end

    it "Marks My Draft Posts only, not plain Filter Blog Posts, when its filter is on" do
      sign_in_as(uno)
      visit filter_blog_posts_path(author_id: uno.id, published: "draft")
      expect(active_links).to eq([ "My Draft Posts" ])
    end
  end
end
