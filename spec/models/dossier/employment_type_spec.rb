# spec/models/dossier/employment_type_spec.rb
require "rails_helper"

RSpec.describe Dossier::EmploymentType, type: :model do
  # ── Database Columns ──────────────────────────────────────────────────────
  describe "Database Columns" do
    it { is_expected.to have_db_column(:name).of_type(:string).with_options(null: false) }
    it { is_expected.to have_db_column(:description).of_type(:text) }
    it { is_expected.to have_db_column(:permanent).of_type(:boolean).with_options(null: false, default: false) }
    it { is_expected.to have_db_column(:personal).of_type(:boolean).with_options(null: false, default: false) }
    it { is_expected.to have_db_column(:career_break).of_type(:boolean).with_options(null: false, default: false) }
    it { is_expected.to have_db_column(:slug).of_type(:string) }
  end

  # ── Associations ──────────────────────────────────────────────────────────
  describe "Associations" do
    it { is_expected.to have_many(:engagements).dependent(:restrict_with_error) }
  end

  it_behaves_like "Dossier named reference data", :dossier_employment_type

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Is not permanent by default" do
      expect(described_class.new.permanent).to be(false)
    end

    it "Is not personal by default" do
      expect(described_class.new.personal).to be(false)
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Is invalid with a nil permanent flag" do
      record = build(:dossier_employment_type, permanent: nil)
      expect(record).not_to be_valid
      expect(record.errors[:permanent]).to be_present
    end

    it "Is invalid with a nil personal flag" do
      record = build(:dossier_employment_type, personal: nil)
      expect(record).not_to be_valid
      expect(record.errors[:personal]).to be_present
    end

    it "Is invalid as both a career break and permanent" do
      record = build(:dossier_employment_type, :career_break, :permanent)
      expect(record).not_to be_valid
      expect(record.errors[:career_break]).to include("can't be both a career break and permanent")
    end

    it "Is invalid as both a career break and personal" do
      record = build(:dossier_employment_type, :career_break, :personal)
      expect(record).not_to be_valid
      expect(record.errors[:career_break]).to include("can't be both a career break and personal")
    end
  end

  # 3) Alternative Paths ──────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Can be marked permanent" do
      expect(create(:dossier_employment_type, :permanent).permanent).to be(true)
    end

    it "Makes its Engagements personal" do
      expect(build(:dossier_engagement, :personal)).to be_personal
      expect(build(:dossier_engagement)).not_to be_personal
    end

    it "Makes its Engagements career breaks" do
      expect(build(:dossier_engagement, :career_break)).to be_career_break
      expect(build(:dossier_engagement)).not_to be_career_break
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Allows more than one permanent type" do
      create(:dossier_employment_type, :permanent, name: "Permanent Employment")
      expect(build(:dossier_employment_type, :permanent, name: "Fixed Term")).to be_valid
    end
  end
end
