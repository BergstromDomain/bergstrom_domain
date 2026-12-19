# spec/models/snag_spec.rb
require "rails_helper"

RSpec.describe Snag, type: :model do
  subject(:snag) { build(:snag) }

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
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

    it "Refuses an unknown Type as a validation error, and an unknown Status or Priority value" do
      snag.kind = "urgent"
      expect(snag).not_to be_valid
      expect(snag.errors[:kind]).to include("is not included in the list")
      expect { snag.status = "urgent" }.to raise_error(ArgumentError)
      expect { snag.priority = "urgent" }.to raise_error(ArgumentError)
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

    it "Names each Status for people, with Won't Do spelt properly" do
      labels = Snag.statuses.keys.map { |status| Snag.new(status: status).status_label }
      expect(labels).to eq([ "New", "In Progress", "Blocked", "Done", "Won't Do" ])
    end
  end
end
