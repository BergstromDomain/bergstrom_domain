# spec/models/snag_spec.rb
require "rails_helper"

RSpec.describe Snag, type: :model do
  subject(:snag) { build(:snag) }

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Works out the app a page belongs to from its path" do
      expect({
        "/events/1" => Snag.app_for_path("/events/1"),
        "/blog-posts/a-post" => Snag.app_for_path("/blog-posts/a-post"),
        "/recipes/pasta" => Snag.app_for_path("/recipes/pasta"),
        "/dossier/engagements" => Snag.app_for_path("/dossier/engagements"),
        "/docket" => Snag.app_for_path("/docket"),
        "/snag/snags/mine" => Snag.app_for_path("/snag/snags/mine"),
        "/" => Snag.app_for_path("/"),
        "/settings" => Snag.app_for_path("/settings")
      }).to eq(
        "/events/1" => "event_tracker", "/blog-posts/a-post" => "blog_posts", "/recipes/pasta" => "recipes",
        "/dossier/engagements" => "dossier", "/docket" => "docket", "/snag/snags/mine" => "snag",
        "/" => "core", "/settings" => "core"
      )
    end

    it "Gives every app's landing page its own app" do
      paths = %w[/event_tracker /chronicle /cookbook /dossier /docket /snag]
      expect(paths.map { |path| Snag.app_for_path(path) })
        .to eq(%w[event_tracker blog_posts recipes dossier docket snag])
    end

    it "Names only controllers the routes really have in its app table" do
      routed = Rails.application.routes.routes.filter_map { |route| route.defaults[:controller] }.uniq
      expect(Snag::APP_FOR_CONTROLLER.keys - routed).to be_empty
    end

    it "Keeps the page a snag was reported from" do
      snag.page_url = "/recipes/pasta"
      snag.save!
      expect(snag.reload.page_url).to eq("/recipes/pasta")
    end

    it "Is valid with a Summary, a Description, an App and a Reporter" do
      expect(snag).to be_valid
    end

    it "Starts as a New, Medium-priority Bug from a user" do
      fresh = Snag.new
      expect(fresh).to have_attributes(status: "new", priority: "medium", kind: "bug", source: "user")
    end

    it "Belongs to its Reporter, who has many snags" do
      snag.save!
      expect(snag.user.snags).to contain_exactly(snag)
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Drops a Page that isn't a path on this site, and stays valid" do
      [ "https://evil.example/x", "//evil.example/x", "/\\evil.example", "javascript:alert(1)", "recipes/pasta" ].each do |bad|
        snag.page_url = bad
        expect(snag.page_url).to be_nil, "kept #{bad.inspect}"
        expect(snag).to be_valid
      end
    end

    it "Refuses a snag without a Summary" do
      snag.summary = ""
      expect(snag).not_to be_valid
      expect(snag.errors[:summary]).to include("can't be blank")
    end

    it "Refuses a snag without a Description" do
      snag.description = ""
      expect(snag).not_to be_valid
      expect(snag.errors[:description]).to include("can't be blank")
    end

    it "Refuses a Summary over 120 characters" do
      snag.summary = "a" * 121
      expect(snag).not_to be_valid
      expect(snag.errors[:summary]).to be_present
    end

    it "Refuses an App that isn't a catalogue app or Core" do
      %w[photo_albums nonsense].each do |app|
        snag.app = app
        expect(snag).not_to be_valid, app
        expect(snag.errors[:app]).to be_present
      end
    end

    it "Refuses a snag without a Reporter, Priority, Status or Type" do
      expect(build(:snag, user: nil)).not_to be_valid
      %i[priority status kind].each do |field|
        record = build(:snag)
        record.public_send(:"#{field}=", nil)
        expect(record).not_to be_valid, field
      end
    end

    it "Keeps Priority NOT NULL in the database too" do
      snag.save!
      expect { snag.update_column(:priority, nil) }.to raise_error(ActiveRecord::NotNullViolation)
    end
  end

  # 3) Alternative Paths ──────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Drops the query string and the fragment from the Page" do
      snag.page_url = "/blog-posts?category=7#top"
      expect(snag.page_url).to eq("/blog-posts")
    end

    it "Accepts Core as the App" do
      snag.app = "core"
      expect(snag).to be_valid
    end

    it "Accepts every catalogue app as the App" do
      AppCatalog.all.each do |catalogued|
        snag.app = catalogued.key.to_s
        expect(snag).to be_valid, catalogued.key
      end
    end

    it "Accepts a New Feature and Other as the Type" do
      %w[new_feature other].each do |kind|
        snag.kind = kind
        expect(snag).to be_valid
      end
    end

    it "Has Won't Do among the statuses" do
      expect(Snag.statuses.keys).to eq(%w[new in_progress blocked done wont_do])
    end

    it "Orders priorities from Critical to Low" do
      expect(Snag.priorities.keys).to eq(%w[critical high medium low])
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Allows many snags without a ToDo key but refuses two with the same key (Snag #109)" do
      reporter = create(:user)
      create_list(:snag, 2, user: reporter, todo_key: nil)
      create(:snag, user: reporter, todo_key: "abc123")
      expect(Snag.where(todo_key: nil).count).to eq(2)

      duplicate = build(:snag, user: reporter, todo_key: "abc123")
      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:todo_key]).to include("has already been taken")
      # The partial unique index refuses it too, past the validation (two imports racing).
      expect { duplicate.save!(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
    end

    it "Calls a page that doesn't exist Core, and keeps its path" do
      expect(Snag.app_for_path("/no-such-page")).to eq("core")
      snag.page_url = "/no-such-page"
      expect(snag.page_url).to eq("/no-such-page")
    end

    it "Calls a missing or outside page Core" do
      expect([ nil, "", "https://evil.example/recipes/x" ].map { |path| Snag.app_for_path(path) }).to all(eq("core"))
    end

    it "Drops a Page over 500 characters, and keeps one of exactly 500" do
      snag.page_url = "/" + ("a" * 500)
      expect(snag.page_url).to be_nil
      snag.page_url = "/" + ("a" * 499)
      expect(snag.page_url.length).to eq(500)
    end

    it "Counts its comments and replies, starting at none" do
      saved = create(:snag)
      expect(saved.comments_count).to eq(0)

      thread = create(:comment, commentable: saved, user: saved.user)
      create(:comment, commentable: saved, user: saved.user, parent: thread)

      expect(saved.reload.comments_count).to eq(2)
    end

    it "Accepts a Summary of exactly 120 characters, and strips spaces" do
      snag.summary = "a" * 120
      expect(snag).to be_valid
      snag.summary = "  Broken link  "
      snag.validate
      expect(snag.summary).to eq("Broken link")
    end

    it "Treats a Summary of only spaces as blank" do
      snag.summary = "   "
      expect(snag).not_to be_valid
    end

    it "Treats an empty editor as no Description" do
      snag.description = "<div><br></div>"
      expect(snag).not_to be_valid
      expect(snag.errors[:description]).to include("can't be blank")
    end

    it "Keeps Swedish letters in the Summary" do
      snag.summary = "Åäö fel på sidan"
      snag.save!
      expect(snag.reload.summary).to eq("Åäö fel på sidan")
    end

    it "Names the snag by its number in toasts" do
      stubbed = build_stubbed(:snag)
      expect(stubbed.to_toast_label).to eq("Snag ##{stubbed.id}")
    end

    it "Refuses an unknown Type, Status or Priority as a validation error" do
      snag.kind = "urgent"
      expect(snag).not_to be_valid
      expect(snag.errors[:kind]).to include("is not included in the list")
      snag.status = "urgent"
      snag.priority = "urgent"
      expect(snag).not_to be_valid
      expect(snag.errors[:status]).to include("is not included in the list")
      expect(snag.errors[:priority]).to include("is not included in the list")
    end

    it "Lists the App choices as every catalogue app in brand order, then Core" do
      expect(Snag.app_options.map(&:last)).to eq(AppCatalog.all.map { |a| a.key.to_s } + [ "core" ])
      expect(Snag.app_options.last.first).to start_with("Core")
    end

    it "Orders snags reported at the same moment by number, newest first" do
      moment = Time.zone.local(2026, 12, 19, 12, 0)
      older = create(:snag, created_at: moment)
      newer = create(:snag, created_at: moment)
      earliest = create(:snag, created_at: moment - 1.day)
      expect(Snag.newest_first).to eq([ newer, older, earliest ])
    end

    it "Refuses a Fixed In over 100 characters" do
      snag.fixed_in = "a" * 101
      expect(snag).not_to be_valid
      expect(snag.errors[:fixed_in]).to be_present
      snag.fixed_in = "a" * 100
      expect(snag).to be_valid
    end

    it "Strips spaces from Fixed In and keeps it optional" do
      snag.fixed_in = "  #183  "
      expect(snag.fixed_in).to eq("#183")
      snag.fixed_in = ""
      expect(snag.fixed_in).to be_nil
      expect(snag).to be_valid
    end

    it "Sorts by Priority and Status rank, App by name, ties newest first" do
      low = create(:snag, priority: :low, status: :done, app: "snag")
      critical = create(:snag, priority: :critical, status: :blocked, app: "blog_posts")
      medium_a = create(:snag, priority: :medium, status: :new, app: "core")
      medium_b = create(:snag, priority: :medium, status: :new, app: "core")

      expect(Snag.sorted_by("priority", "asc")).to eq([ critical, medium_b, medium_a, low ])
      expect(Snag.sorted_by("priority", "desc")).to eq([ low, medium_b, medium_a, critical ])
      expect(Snag.sorted_by("status", "asc")).to eq([ medium_b, medium_a, critical, low ])
      expect(Snag.sorted_by("app", "asc")).to eq([ critical, low, medium_b, medium_a ])
      expect(Snag.sorted_by("reported", "asc")).to eq([ low, critical, medium_a, medium_b ])
      expect(Snag.sorted_by("number", "desc")).to eq([ medium_b, medium_a, critical, low ])

      low.update_column(:app, "retired_app")
      expect(Snag.sorted_by("app", "asc").last).to eq(low)
    end

    it "Filters to the open snags by default, and ignores unknown filter values" do
      open_snag = create(:snag, status: :in_progress)
      done = create(:snag, status: :done)

      expect(Snag.filtered).to contain_exactly(open_snag)
      expect(Snag.filtered(status: "all")).to contain_exactly(open_snag, done)
      expect(Snag.filtered(status: "done")).to contain_exactly(done)
      expect(Snag.filtered(status: "urgent", app: "nonsense", kind: "x", priority: "y")).to contain_exactly(open_snag)
    end

    it "Names each Status for people, with Won't Do spelt properly" do
      labels = Snag.statuses.keys.map { |status| Snag.new(status: status).status_label }
      expect(labels).to eq([ "New", "In Progress", "Blocked", "Done", "Won't Do" ])
    end
  end
end
