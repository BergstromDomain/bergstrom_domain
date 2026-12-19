# spec/models/app_catalog_upcoming_spec.rb
require "rails_helper"

# The home page's "Coming Soon" apps. The rule (BergstromDomain_Feature_Home_Page.md, Q-D1 and Q-B11):
# a planned app is shown when its plan doc (docs/context-prompts/{future,active}/<Plan>_App.md) has a
# Tag line, its landing image docs/design/landing-pages/<Plan>_Landingpage_Wide.png exists, and it isn't
# built yet (not in AppCatalog::APPS). The list lives in code; the rule examples below read the docs and
# fail when the two disagree, so adding an image or building an app prompts a one-line change.
RSpec.describe "AppCatalog upcoming apps" do
  def planned_apps_meeting_the_rule
    built = AppCatalog.all.map(&:brand)

    Dir.glob(Rails.root.join("docs/context-prompts/{future,active}/*_App.md")).sort.filter_map do |path|
      text = File.read(path)
      plan = File.basename(path, "_App.md")
      tagline = text[/^\* \*\*Tag line:\*\* (.+?\.)(?: \(.*\))?$/, 1]
      brand = text[/should be named \*\*([^*]+)\*\*/, 1]
      category = text[/^\* \*\*Category:\*\* (Personal|Professional)/, 1]
      image = Rails.root.join("docs/design/landing-pages/#{plan}_Landingpage_Wide.png")

      # A doc that mentions a Tag line, or meets the rule, must parse: otherwise a reworded line would
      # silently drop the app from the rule instead of failing here.
      raise "#{plan}_App.md mentions a Tag line that doesn't parse" if tagline.nil? && text.match?(/Tag line:/i)
      raise "#{plan}_App.md has a Tag line but no 'should be named **Brand**' line" if tagline && brand.nil?

      next if tagline.nil? || !image.exist? || built.include?(brand)

      { plan: plan, brand: brand, category: category&.downcase&.to_sym, tagline: tagline }
    end
  end

  let(:valid_attributes) do
    { plan: "Gallery", brand: "Gallery", category: :personal, tagline: "Keep, sort, and share your photos and videos." }
  end

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Lists the Personal Coming Soon apps in brand order" do
      expect(AppCatalog.upcoming_personal.map(&:brand))
        .to eq(%w[Gallery Logbook Meeple Relay Songbook Tasting Verse Voyage])
    end

    it "Lists the Professional Coming Soon apps in brand order" do
      expect(AppCatalog.upcoming_professional.map(&:brand))
        .to eq([ "Agentic Engineering", "AI Evaluation", "AI Governance", "AI-Assisted Testing", "Continuous Quality" ])
    end

    it "Lists exactly the planned apps with a tag line and a landing image that aren't built yet" do
      listed = AppCatalog.upcoming.map(&:to_h)
      expected = planned_apps_meeting_the_rule

      missing = expected.map { |app| app[:plan] } - listed.map { |app| app[:plan] }
      extra = listed.map { |app| app[:plan] } - expected.map { |app| app[:plan] }
      expect(missing).to be_empty, "add to AppCatalog::UPCOMING: #{missing.join(', ')}"
      expect(extra).to be_empty, "no longer meets the rule (built, or no tag line or image): #{extra.join(', ')}"
      expect(listed).to match_array(expected)
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Never lists a built app as Coming Soon" do
      expect(AppCatalog.upcoming.map(&:brand) & AppCatalog.all.map(&:brand)).to be_empty
    end

    it "Refuses an upcoming app with an unknown category" do
      expect { AppCatalog::Upcoming.new(**valid_attributes, category: :hobby) }
        .to raise_error(ArgumentError, /hobby/)
    end

    it "Refuses an upcoming app without a tag line" do
      expect { AppCatalog::Upcoming.new(**valid_attributes, tagline: " ") }
        .to raise_error(ArgumentError, /tag line/)
    end

    it "Refuses an upcoming app without a brand" do
      expect { AppCatalog::Upcoming.new(**valid_attributes, brand: "") }
        .to raise_error(ArgumentError, /brand/)
    end
  end

  # 3) Alternative Paths ──────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Accepts the category as a string" do
      expect(AppCatalog::Upcoming.new(**valid_attributes, category: "professional").category).to eq(:professional)
    end

    it "Gives each upcoming app a lowercase slug from its plan name, for its thumbnail" do
      app = AppCatalog::Upcoming.new(**valid_attributes, plan: "AI_Assisted_Testing", brand: "AI-Assisted Testing")
      expect(app.slug).to eq("ai_assisted_testing")
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Gives every upcoming app a one-sentence tag line" do
      AppCatalog.upcoming.each do |app|
        expect(app.tagline).to match(/\A[A-Z][^.]*\.\z/), "#{app.brand}: #{app.tagline.inspect}"
      end
    end

    it "Has unique plans and brands" do
      expect(AppCatalog.upcoming.map(&:plan)).to eq(AppCatalog.upcoming.map(&:plan).uniq)
      expect(AppCatalog.upcoming.map(&:brand)).to eq(AppCatalog.upcoming.map(&:brand).uniq)
    end

    it "Splits the upcoming apps between the two categories with none left over" do
      expect(AppCatalog.upcoming_personal + AppCatalog.upcoming_professional).to match_array(AppCatalog.upcoming)
    end
  end
end
