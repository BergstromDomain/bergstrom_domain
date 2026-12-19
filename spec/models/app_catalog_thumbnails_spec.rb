# spec/models/app_catalog_thumbnails_spec.rb
require "rails_helper"
require "vips"

# The home page shows every built app (AppCatalog.all) and every Coming Soon app (AppCatalog.upcoming) as a
# 16:9 card. Each card's image is app/assets/images/app-thumbnails/<slug>.jpg, a 960×540 centre crop of the
# app's landing image (BergstromDomain_Feature_Home_Page.md, Block 2). These examples fail when an app is
# added to either list without its thumbnail.
RSpec.describe "AppCatalog thumbnails" do
  def thumbnail_file(app) = Rails.root.join("app/assets/images", app.thumbnail)

  def every_app = AppCatalog.all + AppCatalog.upcoming

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Has a thumbnail for every built app" do
      missing = AppCatalog.all.reject { |app| thumbnail_file(app).exist? }.map(&:brand)
      expect(missing).to be_empty, "add app-thumbnails for: #{missing.join(', ')}"
    end

    it "Has a thumbnail for every Coming Soon app" do
      missing = AppCatalog.upcoming.reject { |app| thumbnail_file(app).exist? }.map(&:brand)
      expect(missing).to be_empty, "add app-thumbnails for: #{missing.join(', ')}"
    end

    it "Names a built app's thumbnail after its brand" do
      expect(AppCatalog.fetch(:blog_posts).thumbnail).to eq("app-thumbnails/chronicle.jpg")
    end

    it "Names a Coming Soon app's thumbnail after its plan" do
      app = AppCatalog.upcoming.find { |a| a.plan == "AI_Assisted_Testing" }
      expect(app.thumbnail).to eq("app-thumbnails/ai_assisted_testing.jpg")
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Keeps no thumbnail that no app uses" do
      used = every_app.map { |app| File.basename(app.thumbnail) }
      on_disk = Dir.children(Rails.root.join("app/assets/images/app-thumbnails"))
      expect(on_disk - used).to be_empty, "no app uses: #{(on_disk - used).join(', ')}"
    end
  end

  # 3) Alternative Paths ──────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Names every thumbnail in lower case with underscores" do
      expect(every_app.map(&:thumbnail)).to all(match(%r{\Aapp-thumbnails/[a-z_]+\.jpg\z}))
    end

    it "Names a Coming Soon app's thumbnail after its plan, whatever its brand" do
      AppCatalog.upcoming.each do |app|
        expect(app.thumbnail).to eq("app-thumbnails/#{app.plan.downcase}.jpg")
      end
    end

    it "Gives a built app whose brand has a space or a hyphen an underscore name, as it had when upcoming" do
      app = AppCatalog::App.new(key: :photo_albums, brand: "AI-Assisted Testing", path_helper: :root_path,
                                category: :professional, tagline: "Put AI agents to work in test delivery.")
      expect(app.thumbnail).to eq("app-thumbnails/ai_assisted_testing.jpg")
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Makes every thumbnail 960×540" do
      wrong = every_app.select { |app| thumbnail_file(app).exist? }.filter_map do |app|
        image = Vips::Image.new_from_file(thumbnail_file(app).to_s)
        "#{app.brand} is #{image.width}×#{image.height}" unless [ image.width, image.height ] == [ 960, 540 ]
      end
      expect(wrong).to be_empty, wrong.join("; ")
    end

    it "Gives every app a different thumbnail" do
      expect(every_app.map(&:thumbnail)).to eq(every_app.map(&:thumbnail).uniq)
    end
  end
end
