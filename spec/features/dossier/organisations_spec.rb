# spec/features/dossier/organisations_spec.rb
require "rails_helper"

RSpec.describe "Dossier Organisations", type: :feature do
  let(:factory)     { :dossier_organisation }
  let(:model)       { Dossier::Organisation }
  let(:singular)    { "Organisation" }
  let(:plural)      { "Organisations" }
  let(:index_path)  { dossier_organisations_path }
  let(:new_path)    { new_dossier_organisation_path }
  let(:record_name) { "Northwind Transport Authority" }
  let!(:transport)  { create(:dossier_industry, name: "Transport") }

  def sortable_attributes(text) = { name: text }
  def fill_name(text) = fill_in("Name", with: text)

  def fill_valid_form
    fill_name(record_name)
    fill_in "Abbreviation", with: "NTA"
    select "Transport", from: "Industry"
    fill_in "Website", with: "https://northwind.example"
  end

  it_behaves_like "Dossier reference data pages", content_creators_can_create: true

  # The list: an A–Ö bar over one card per Organisation (logo, name and
  # website, then the whole description).
  describe "List (A–Ö and cards)" do
    def names = all("[data-testid='reference-data-name']").map(&:text)
    def card(name) = find("[data-testid='reference-data-row']", text: name)
    def letter_link(letter) = find("[data-testid='az-nav'] a", exact_text: letter)
    def disabled_letters = all("[data-testid='az-nav-link-disabled']").map(&:text)

    describe "Happy Path" do
      it "Shows Gary a card per Organisation: logo, name and website on top, the whole description below" do
        create(:dossier_organisation, name: "Northwind", website_url: "https://northwind.example/",
                                      description: "Runs the buses.\nAnd the ferries.")
        visit index_path

        north = card("Northwind")
        head = north.find("[data-testid='organisation-card-head']")
        expect(head).to have_css("[data-testid='organisation-logo-placeholder']")
        expect(head).to have_link("Northwind", href: dossier_organisation_path(Dossier::Organisation.find_by(name: "Northwind")))
        link = head.find("[data-testid='reference-data-website'] a")
        expect([ link.text, link[:href], link[:target], link[:rel] ])
          .to eq([ "northwind.example", "https://northwind.example/", "_blank", "noopener" ])
        description = north.find("[data-testid='reference-data-description']")
        expect(description).to have_text("Runs the buses.")
        expect(description).to have_css("br")
      end

      it "Shows only one letter's Organisations once Gary picks it, and all of them again from All" do
        %w[Apple Atlassian Bosch].each { |name| create(:dossier_organisation, name: name) }
        visit index_path
        expect(page).to have_css("[data-testid='az-nav-all'].az-nav__link--active")

        letter_link("A").click
        expect(names).to eq(%w[Apple Atlassian])
        expect(page).to have_css("[data-testid='az-nav'] .az-nav__link--active", exact_text: "A")

        click_link "All"
        expect(names).to eq(%w[Apple Atlassian Bosch])
      end
    end

    describe "Negative Path" do
      it "Disables the letters no Organisation starts with" do
        create(:dossier_organisation, name: "Apple")
        visit index_path

        expect(disabled_letters).to include("B", "Z", "Ö")
        expect(disabled_letters).not_to include("A")
      end

      it "Shows every Organisation for a letter that isn't on the bar" do
        %w[Apple Bosch].each { |name| create(:dossier_organisation, name: name) }
        visit dossier_organisations_path(letter: "bogus")

        expect(names).to eq(%w[Apple Bosch])
        expect(page).to have_css("[data-testid='az-nav-all'].az-nav__link--active")
      end
    end

    describe "Alternative Paths" do
      it "Takes a lower-case letter, and leaves the website and description out when there are none" do
        create(:dossier_organisation, name: "bosch", website_url: nil, description: nil)
        visit dossier_organisations_path(letter: "b")

        expect(names).to eq(%w[bosch])
        expect(card("bosch").find("[data-testid='reference-data-website']").text).to eq("")
        expect(card("bosch")).not_to have_css("[data-testid='reference-data-description']")
      end
    end

    describe "Edge Cases" do
      it "Files a Swedish name under its own letter, after Z" do
        %w[Zenith Åkerman Örebro].each { |name| create(:dossier_organisation, name: name) }
        visit index_path
        expect(page.all("[data-testid='az-nav'] a").map(&:text).last(3)).to eq(%w[Z Å Ö])

        letter_link("Å").click
        expect(names).to eq(%w[Åkerman])
      end

      it "Says so when a letter has no Organisations, keeping the bar" do
        create(:dossier_organisation, name: "Apple")
        visit dossier_organisations_path(letter: "Q")

        expect(page).to have_selector("[data-testid='organisations-letter-empty']", text: "No Organisations start with Q.")
        expect(page).to have_selector("[data-testid='az-nav']")
        expect(page).not_to have_selector("[data-testid='empty-state']")
      end
    end
  end

  describe "Happy Path" do
    context "Organisation" do
      it "Shows the abbreviation, industry and website" do
        sign_in_as(create(:user, :admin))
        visit new_path
        fill_valid_form
        click_button "Create Organisation"

        expect(page).to have_selector("[data-testid='detail-abbreviation']", text: "NTA")
        expect(page).to have_selector("[data-testid='detail-industry']", text: "Transport")
        expect(page).to have_link("https://northwind.example", href: "https://northwind.example")
      end

      it "Lists your own Credentials the Organisation issued, of any type, not anyone else's" do
        charlie = create(:user, :content_creator)
        ni = create(:dossier_organisation, name: "National Instruments")
        create(:dossier_credential, user: charlie, provider: ni, title: "LabVIEW Core 1", skills_text: "LabVIEW")
        create(:dossier_credential, :certification, user: charlie, provider: ni, title: "Certified LabVIEW Developer")
        create(:dossier_credential, provider: ni, title: "Someone Else's Course")
        sign_in_as(charlie)
        visit dossier_organisation_path(ni)

        within("[data-testid='organisation-credentials']") do
          expect(page).to have_selector("h2", text: "Your Credentials")
          expect(page).to have_link("LabVIEW Core 1")
          expect(page).to have_link("Certified LabVIEW Developer")
          expect(page).not_to have_content("Someone Else's Course")
        end
      end
    end
  end

  describe "Happy Path" do
    context "Organisation as Vendor or Customer" do
      it "Lists your Assignments where it's a Vendor or a Customer, with the scope" do
        charlie = create(:user, :content_creator)
        pwc = create(:dossier_organisation, name: "PwC")
        engagement = create(:dossier_engagement, user: charlie)
        alpha = create(:dossier_assignment, engagement: engagement, project: "Alpha",
                                            client: create(:dossier_organisation, name: "Queensland Government", abbreviation: "QG"))
        beta = create(:dossier_assignment, engagement: engagement, project: "Beta",
                                           client: create(:dossier_organisation, name: "Westpac"))
        create(:dossier_assignment_partner, assignment: alpha, organisation: pwc, scope: "Built the software")
        create(:dossier_assignment_partner, :customer, assignment: beta, organisation: pwc)
        sign_in_as(charlie)
        visit dossier_organisation_path(pwc)

        within("[data-testid='organisation-as-vendor']") do
          expect(page).to have_selector("h2", text: "Your Assignments As Vendor")
          expect(page).to have_link("QG - Alpha", href: dossier_assignment_path(alpha))
          expect(page).to have_text("Built the software")
        end
        expect(page).to have_selector("[data-testid='organisation-as-customer']", text: "Westpac - Beta")
      end
    end
  end

  describe "Negative Path" do
    context "Organisation as Vendor or Customer" do
      it "Shows nobody else your Vendor and Customer links" do
        pwc = create(:dossier_organisation, name: "PwC")
        create(:dossier_assignment_partner, organisation: pwc)
        sign_in_as(create(:user, :content_creator))
        visit dossier_organisation_path(pwc)

        expect(page).to have_selector("[data-testid='reference-data-name']", text: "PwC")
        expect(page).not_to have_selector("[data-testid='organisation-as-vendor']")
      end

      it "Won't delete an Organisation that's a Vendor or Customer" do
        pwc = create(:dossier_organisation, name: "PwC")
        create(:dossier_assignment_partner, :customer, organisation: pwc)
        sign_in_as(create(:user, :admin))
        visit dossier_organisation_path(pwc)
        click_button "Delete Organisation"

        expect(page).to have_content("Cannot delete record because dependent assignment partners exist")
        expect(Dossier::Organisation.exists?(pwc.id)).to be(true)
      end
    end
  end

  describe "Negative Path" do
    context "Organisation" do
      it "Rejects a website that isn't an http(s) URL" do
        sign_in_as(create(:user, :admin))
        visit new_path
        fill_valid_form
        fill_in "Website", with: "northwind.example"
        click_button "Create Organisation"

        expect(page).to have_content("must start with http:// or https://")
      end

      it "Shows a visitor no Credentials panel" do
        ni = create(:dossier_organisation, name: "National Instruments")
        create(:dossier_credential, provider: ni, title: "LabVIEW Core 1")
        visit dossier_organisation_path(ni)

        expect(page).to have_selector("[data-testid='reference-data-name']", text: "National Instruments")
        expect(page).not_to have_selector("[data-testid='organisation-credentials']")
      end
    end
  end

  describe "Products (Organisation as a Skill's vendor)" do
    let!(:microsoft) { create(:dossier_organisation, name: "Microsoft") }

    # 1) Happy Path ─────────────────────────────────────────────────────────────
    describe "Happy Path" do
      it "Lists the Skills it makes as Products, by their shown names, to Gary too" do
        project = create(:dossier_skill, name: "Project", vendor: microsoft, show_vendor_in_name: true)
        create(:dossier_skill, name: "Excel", vendor: microsoft)
        visit dossier_organisation_path(microsoft)

        products = find("[data-testid='organisation-products']")
        expect(products.all("li").map(&:text)).to eq([ "Excel", "Microsoft Project" ])
        expect(products).to have_link("Microsoft Project", href: dossier_skill_path(project))
      end
    end

    # 2) Negative Path ──────────────────────────────────────────────────────────
    describe "Negative Path" do
      it "Won't delete an Organisation that is a Skill's vendor" do
        create(:dossier_skill, name: "Project", vendor: microsoft)
        sign_in_as(create(:user, :admin))
        visit dossier_organisation_path(microsoft)
        click_button "Delete Organisation"

        expect(page).to have_content("Cannot delete record because dependent products exist")
        expect(Dossier::Organisation.exists?(microsoft.id)).to be(true)
      end
    end

    # 4) Edge Cases ─────────────────────────────────────────────────────────────
    describe "Edge Cases" do
      it "Shows no Products panel when it makes no Skills" do
        visit dossier_organisation_path(microsoft)

        expect(page).not_to have_selector("[data-testid='organisation-products']")
      end
    end
  end
end
