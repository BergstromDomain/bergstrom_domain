# spec/services/guide_page_loader_spec.rb

require "rails_helper"

RSpec.describe GuidePageLoader do
  let(:directory) { Pathname.new(Dir.mktmpdir) }

  after { FileUtils.remove_entry(directory) }

  def write_page(name, title:, app_section: "recipes", body: "Some help.", **flags)
    front_matter = { "title" => title, "app_section" => app_section }.merge(flags.transform_keys(&:to_s))
    directory.join(name).write("#{front_matter.to_yaml}---\n\n#{body}\n")
  end

  def load_pages
    described_class.new(directory).call
  end

  def write_image(name)
    directory.join("images").mkpath
    directory.join("images", name).binwrite("\x89PNG\r\n\x1A\n".b)
  end

  def image_url(name)
    "/user-guide/images/#{directory.basename}/#{name}"
  end

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Creates a guide page from each Markdown file's front matter and body" do
      write_page("01_overview.md", title: "Cookbook Overview", body: "## Welcome\n\nHello.",
        supports_guest: true, supports_user: true, supports_content_creator: false)

      result = load_pages

      page = GuidePage.find_by!(title: "Cookbook Overview")
      expect(page).to have_attributes(app_section: "recipes", supports_guest: true, supports_user: true,
        supports_content_creator: false)
      expect(page.body).to eq("## Welcome\n\nHello.")
      expect(result).to eq(created: [ "Cookbook Overview" ], updated: [], unchanged: [])
    end

    it "Updates an existing page with the same title, ignoring case, instead of duplicating it" do
      existing = create(:guide_page, title: "cookbook overview", app_section: "recipes", body: "Old text.")
      write_page("01_overview.md", title: "Cookbook Overview", body: "New text.")

      result = load_pages

      expect(GuidePage.count).to eq(1)
      expect(existing.reload).to have_attributes(title: "Cookbook Overview", body: "New text.")
      expect(result[:updated]).to eq([ "Cookbook Overview" ])
    end

    it "Points an image in the page's images folder at the guide image route" do
      write_image("left_nav.png")
      write_page("01_overview.md", title: "Cookbook Overview", body: "Use the menu.\n\n![The Cookbook left nav](images/left_nav.png)")

      load_pages

      expect(GuidePage.first.body).to eq("Use the menu.\n\n![The Cookbook left nav](#{image_url('left_nav.png')})")
    end

    it "Takes each page's position from its file name's number, so a story reads in order" do
      write_page("02_gary_signs_up.md", title: "Gary Signs Up")
      write_page("10_adam.md", title: "Adam")

      load_pages

      expect(GuidePage.find_by!(title: "Gary Signs Up").position).to eq(2)
      expect(GuidePage.find_by!(title: "Adam").position).to eq(10)
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Rejects a file without front matter, naming the file and saving nothing" do
      write_page("01_good.md", title: "Good Page")
      directory.join("02_bad.md").write("Just a body.\n")

      expect { load_pages }.to raise_error(GuidePageLoader::Error, /02_bad\.md/)
      expect(GuidePage.count).to eq(0)
    end

    it "Rejects an invalid page, naming the file and the problem" do
      write_page("01_bad.md", title: "Bad Section", app_section: "no_such_app")

      expect { load_pages }.to raise_error(GuidePageLoader::Error, /01_bad\.md.*App section/)
    end

    it "Rejects an image that isn't in the images folder, naming the file and the image" do
      write_page("01_overview.md", title: "Cookbook Overview", body: "![The left nav](images/left_nav.png)")

      expect { load_pages }.to raise_error(GuidePageLoader::Error, %r{01_overview\.md.*images/left_nav\.png})
      expect(GuidePage.count).to eq(0)
    end

    it "Rejects an image without alt text" do
      write_image("left_nav.png")
      write_page("01_overview.md", title: "Cookbook Overview", body: "![](images/left_nav.png)")

      expect { load_pages }.to raise_error(GuidePageLoader::Error, /01_overview\.md.*alt text/)
    end

    it "Rejects an image name the guide image route can't serve" do
      write_image("Left Nav.png")
      write_page("01_overview.md", title: "Cookbook Overview", body: "![The left nav](images/Left Nav.png)")

      expect { load_pages }.to raise_error(GuidePageLoader::Error, /lowercase/)
    end

    it "Rejects a directory that doesn't exist" do
      expect { described_class.new(directory.join("missing")).call }.to raise_error(GuidePageLoader::Error, /missing/)
    end
  end

  # 3) Alternative Paths ──────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Leaves an identical page untouched" do
      write_page("01_overview.md", title: "Cookbook Overview")
      load_pages

      expect { expect(load_pages).to eq(created: [], updated: [], unchanged: [ "Cookbook Overview" ]) }
        .not_to(change { GuidePage.first.updated_at })
    end

    it "Leaves images that point elsewhere as they are" do
      body = "![A logo](/logo.png)\n\n![A photo](https://example.com/photo.png)"
      write_page("01_overview.md", title: "Cookbook Overview", body: body)

      load_pages

      expect(GuidePage.first.body).to eq(body)
    end

    it "Defaults a missing support flag to false" do
      write_page("01_admin.md", title: "Managing Reference Data", app_section: "admin")
      load_pages

      expect(GuidePage.first).to have_attributes(supports_guest: false, supports_user: false, supports_content_creator: false)
    end

    it "Leaves the position empty for a file name without a number" do
      write_page("notes.md", title: "Notes")

      load_pages

      expect(GuidePage.find_by!(title: "Notes").position).to be_nil
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Ignores files that aren't Markdown" do
      write_page("01_overview.md", title: "Cookbook Overview")
      directory.join("notes.txt").write("Not a page")

      expect(load_pages[:created]).to eq([ "Cookbook Overview" ])
    end

    it "Leaves a page with images untouched on a second load" do
      write_image("left_nav.png")
      write_page("01_overview.md", title: "Cookbook Overview", body: "![The left nav](images/left_nav.png)")
      load_pages

      expect(load_pages[:unchanged]).to eq([ "Cookbook Overview" ])
    end

    it "Keeps '---' inside the body" do
      write_page("01_overview.md", title: "Cookbook Overview", body: "Above\n\n---\n\nBelow")
      load_pages

      expect(GuidePage.first.body).to eq("Above\n\n---\n\nBelow")
    end

    it "Loads every page in docs/user-guide/story, in chapter order" do
      result = described_class.new(Rails.root.join("docs/user-guide/story")).call

      expect(result[:created]).to eq([ "Chapter 1: Gary Looks Around", "Chapter 2: Gary Signs Up", "Chapter 3: Ulrika Joins In",
        "Chapter 4: Charlie Creates", "Chapter 5: Adam Looks After the Site" ])
      expect(GuidePage.story.in_reading_order.pluck(:position)).to eq([ 1, 2, 3, 4, 5 ])
    end

    it "Loads every page in docs/user-guide/dossier, with Reference Data in the admin section" do
      result = described_class.new(Rails.root.join("docs/user-guide/dossier")).call

      expect(result[:created]).to eq([ "Your Profile And Timeline", "Writing Achievements", "Skills And Experience",
        "Credentials And Training", "Contributions", "CVs And CV Variants", "Importing A Master CV", "Managing Dossier Reference Data" ])
      expect(GuidePage.find_by!(title: "Managing Dossier Reference Data").app_section).to eq("admin")
      expect(GuidePage.dossier.count).to eq(7)
    end

    it "Loads Sam's page from docs/user-guide/system_admin, in the system-admin-only section" do
      result = described_class.new(Rails.root.join("docs/user-guide/system_admin")).call

      expect(result[:created]).to eq([ "Sam Manages Users" ])
      expect(GuidePage.find_by!(title: "Sam Manages Users").app_section).to eq("system_admin")
    end

    it "Loads every page in docs/user-guide/chronicle" do
      result = described_class.new(Rails.root.join("docs/user-guide/chronicle")).call

      expect(result[:created]).to contain_exactly(
        "Reading Blog Posts", "Writing A Blog Post", "Writing In Markdown",
        "Importing And Downloading Blog Posts", "Chronicle Settings", "Managing Chronicle Reference Data"
      )
      expect(GuidePage.find_by!(title: "Managing Chronicle Reference Data").app_section).to eq("admin")
    end

    it "Loads every page in docs/user-guide/cookbook" do
      result = described_class.new(Rails.root.join("docs/user-guide/cookbook")).call

      expect(result[:created]).to contain_exactly(
        "Finding Recipes", "Writing A Recipe", "Downloading Recipes",
        "Cookbook Settings", "Managing Cookbook Reference Data"
      )
      expect(GuidePage.find_by!(title: "Managing Cookbook Reference Data").app_section).to eq("admin")
    end

    it "Loads every page in docs/user-guide/occasions" do
      result = described_class.new(Rails.root.join("docs/user-guide/occasions")).call

      expect(result[:created]).to contain_exactly(
        "Viewing Events", "People", "Filtering People And Events",
        "Creating Events And People", "Importing And Downloading", "Occasions Settings",
        "Managing Occasions Reference Data"
      )
      expect(GuidePage.find_by!(title: "Managing Occasions Reference Data").app_section).to eq("admin")
    end
  end
end
