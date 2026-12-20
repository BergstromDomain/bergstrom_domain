# spec/features/pages/home_spec.rb
require "rails_helper"

# Home page Block 3 (docs/context-prompts/active/BergstromDomain_Feature_Home_Page.md, TEST DESIGN):
# the hero, the dark Professional band, the Personal band with its rings of app cards, and the Join band
# for signed-out visitors. These run without JavaScript, so they also prove every card and link is in
# the page before the carousel controller turns the lists into rings (home_carousel_spec.rb).
RSpec.describe "Home", type: :feature do
  let(:uno) { create(:user) }
  let(:sam) { create(:user, :system_admin) }

  def ring(testid) = find("[data-testid='#{testid}']")

  def brands_in(testid)
    ring(testid).all("[data-testid='home-card']").map { |card| card.find(".home-card__name").text }
  end

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    before { visit root_path }

    it "Shows Gary the hero with the climbing photo" do
      within("[data-testid='home-hero']") do
        expect(page).to have_css("h1", text: "Hi, I'm Nik Bergström")
        expect(page).to have_text("I'm a test manager and IT consultant in Brisbane")
        expect(page).to have_css("img[src*='home/climbing'][alt^='Nik climbing']")
      end
    end

    it "Jumps from the hero to each band" do
      expect(page).to have_link("See My Professional Work", href: "#professional")
      expect(page).to have_link("Friends And Family", href: "#personal")
      expect(page).to have_css("section#professional")
      expect(page).to have_css("section#personal")
    end

    it "Shows the Professional band in the dark theme with the portrait placeholder" do
      within("section#professional[data-theme='professional']") do
        expect(page).to have_css("h2", text: "More than 25 years in testing, now building with AI")
        expect(page).to have_css("[data-testid='home-portrait'][src*='home/portrait-placeholder'][alt]")
        expect(page).to have_link("Contact Me", href: contact_path)
      end
    end

    it "Shows 'How I build with AI' in four steps with a link to the blog" do
      within("section#professional") do
        expect(page).to have_css("h3", text: "How I build with AI")
        expect(all("ol.home-steps li strong").map(&:text)).to eq([ "Plan", "Test first", "Build", "Check" ])
        expect(page).to have_link("Read The Blog", href: chronicle_path)
      end
    end

    it "Shows Dossier as the Professional app card" do
      dossier = AppCatalog.fetch(:dossier)
      within("[data-testid='home-professional-apps']") do
        card = find("[data-testid='home-card']")
        expect(card).to have_css(".home-card__name", text: "Dossier")
        expect(card).to have_css(".home-card__tagline", text: dossier.tagline)
        expect(card).to have_css("img[src*='app-thumbnails/dossier']")
        expect(card).to have_link(href: dossier_path)
      end
    end

    it "Shows the five Personal apps in the ring, in brand order" do
      expect(brands_in("home-ring-personal")).to eq(%w[Chronicle Cookbook Docket Occasions Snag])
      AppCatalog.personal.each do |app|
        card = ring("home-ring-personal").find("[data-testid='home-card']", text: app.brand)
        expect(card).to have_link(href: Rails.application.routes.url_helpers.public_send(app.path_helper))
        expect(card).to have_css(".home-card__tagline", text: app.tagline)
        expect(card).to have_css("img[src*='#{app.thumbnail.delete_suffix('.jpg')}']")
      end
    end

    it "Shows the Coming Soon rings, greyed, in each band" do
      expect(brands_in("home-ring-personal-soon")).to eq(AppCatalog.upcoming_personal.map(&:brand))
      expect(brands_in("home-ring-professional-soon")).to eq(AppCatalog.upcoming_professional.map(&:brand))
      expect(brands_in("home-ring-personal-soon")).not_to be_empty
      expect(brands_in("home-ring-professional-soon")).not_to be_empty
      all("[data-testid='home-card'].home-card--soon").each do |card|
        expect(card).to have_css(".home-card__badge", text: "Coming Soon")
      end
      expect(ring("home-ring-professional-soon")).to have_css(".home-card__tagline",
                                                              text: AppCatalog.upcoming_professional.first.tagline)
    end

    it "Shows Gary the Join band" do
      within("[data-testid='home-join']") do
        expect(page).to have_css("h2", text: "Do we know each other?")
        expect(page).to have_link("Sign Up", href: sign_up_path)
      end
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Hides the Join band from a signed-in visitor" do
      sign_in_as(uno)
      visit root_path

      expect(page).to have_no_css("[data-testid='home-join']")
      expect(page).to have_no_text("Do we know each other?")
      expect(find("main")).to have_no_link("Sign Up")
      expect(page).to have_css("section#professional")
      expect(page).to have_css("[data-testid='home-ring-personal']")
    end

    it "Gives a Coming Soon card no link" do
      visit root_path

      soon = all("[data-testid='home-card'].home-card--soon")
      expect(soon.size).to eq(AppCatalog.upcoming.size)
      soon.each { |card| expect(card).to have_no_css("a") }
    end

    it "Has nothing left of the old grid page" do
      visit root_path

      expect(page).to have_no_css("[data-testid='home-grid']")
      expect(page).to have_no_css("img[src*='home-hero']")
      expect(page).to have_no_text("For Recruiters")
    end
  end

  # 3) Alternative Paths ──────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Shows a System Admin the same page, without the Join band" do
      sign_in_as(sam)
      visit root_path

      expect(brands_in("home-ring-personal")).to eq(%w[Chronicle Cookbook Docket Occasions Snag])
      expect(page).to have_css("[data-testid='home-professional-apps'] [data-testid='home-card']", count: 1)
      expect(page).to have_no_css("[data-testid='home-join']")
    end

    it "Links to Nik's LinkedIn in a new tab" do
      visit root_path

      link = find_link("Find Me On LinkedIn")
      expect(link[:href]).to eq("https://www.linkedin.com/in/niklasbergstrom/")
      expect(link[:target]).to eq("_blank")
      expect(link[:rel]).to include("noopener")
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    before { visit root_path }

    it "Shows every catalogued app once, never as both built and Coming Soon" do
      names = all("[data-testid='home-card'] .home-card__name").map(&:text)
      expected = AppCatalog.all.map(&:brand) + AppCatalog.upcoming.map(&:brand)

      expect(names).to match_array(expected)
      expect(names.uniq.size).to eq(names.size)
    end

    it "Keeps headings and images accessible" do
      expect(page).to have_css("h1", count: 1)
      %w[home-hero professional personal].each do |id|
        expect(page).to have_css("##{id} h2, [data-testid='#{id}'] h2, [data-testid='#{id}'] h1", minimum: 1)
      end
      all("main img", visible: :all).each { |img| expect(img[:alt]).not_to be_nil, "#{img[:src]} has no alt" }
      expect(page).to have_css(".home-card--soon img", count: AppCatalog.upcoming.size)
      expect(page).to have_no_css(".home-card--soon img:not([alt=''])")
    end

    it "Leaves out a band's Coming Soon ring when no app in it is planned" do
      allow(AppCatalog).to receive(:upcoming_personal).and_return([])
      visit root_path

      expect(page).to have_no_css("[data-testid='home-ring-personal-soon']")
      expect(find("#personal")).to have_no_css("h3", text: "Coming Soon")
      expect(page).to have_css("[data-testid='home-ring-professional-soon']")
    end
  end
end
