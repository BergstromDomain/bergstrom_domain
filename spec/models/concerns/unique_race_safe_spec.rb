# spec/models/concerns/unique_race_safe_spec.rb
require "rails_helper"

# Two admins saving "Thai" and "thai" at the same moment both pass the uniqueness validation; the
# second insert then hits the unique index. UniqueRaceSafe turns that into the validation's own
# "has already been taken" on the field, instead of a 500 (Snag #150). The race is staged by letting
# every uniqueness validation pass, so the insert reaches the index the way the losing request does.
module UniqueRaceSafeSpec
  MODELS = {
    blog_category:         :name,
    cuisine:               :name,
    event_type:            :name,
    food_type:             :name,
    language:              :name,
    guide_page:            :title,
    social_media_platform: :name
  }.freeze
end

RSpec.describe UniqueRaceSafe, type: :model do
  def lose_the_race
    allow_any_instance_of(ActiveRecord::Validations::UniquenessValidator).to receive(:validate_each)
  end

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Saves a record whose name nobody else has taken" do
      expect(build(:cuisine, name: "Lao").save).to be(true)
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    UniqueRaceSafeSpec::MODELS.each do |factory, column|
      it "Returns false and adds :taken to #{column} when another #{factory} with the same #{column} in another case was saved first" do
        existing = create(factory)
        lose_the_race
        duplicate = build(factory, column => existing[column].swapcase)

        expect { expect(duplicate.save).to be(false) }.not_to change(existing.class, :count)
        expect(duplicate.errors.added?(column, :taken)).to be(true)
        expect(duplicate).to be_new_record
      end
    end

    it "Still raises from save!, so imports and seeds stop as before" do
      existing = create(:cuisine, name: "thai")
      lose_the_race

      expect { build(:cuisine, name: "Thai").save! }.to raise_error(ActiveRecord::RecordNotUnique)
      expect(Cuisine.where(id: existing.id).count).to eq(1)
    end

    it "Re-raises a unique error from an index it can't match to a field, rather than hiding it" do
      cuisine = build(:cuisine)
      allow(cuisine).to receive(:create_or_update)
        .and_raise(ActiveRecord::RecordNotUnique, %(PG::UniqueViolation: duplicate key value violates unique constraint "index_somewhere_else"))

      expect { cuisine.save }.to raise_error(ActiveRecord::RecordNotUnique, /index_somewhere_else/)
    end
  end

  # 3) Alternative Paths ───────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Adds the error on Edit too, when renaming to a name another admin just took" do
      create(:cuisine, name: "thai")
      lao = create(:cuisine, name: "Lao")
      lose_the_race

      expect(lao.update(name: "THAI")).to be(false)
      expect(lao.errors.added?(:name, :taken)).to be(true)
      expect(lao.reload.name).to eq("Lao")
    end

    it "Puts the error on Icon when the Event Type icon index is the one hit" do
      existing = create(:event_type)
      lose_the_race
      duplicate = build(:event_type, icon: existing.icon)

      expect(duplicate.save).to be(false)
      expect(duplicate.errors.added?(:icon, :taken)).to be(true)
    end

    it "Puts the error on Code for a Language code clash" do
      existing = create(:language)
      lose_the_race
      duplicate = build(:language, code: existing.code)

      expect(duplicate.save).to be(false)
      expect(duplicate.errors.added?(:code, :taken)).to be(true)
    end

    # Skill Categories are unique by name within their parent: the index is
    # (COALESCE(parent_id, 0), lower(name)), one expression string that doesn't start with lower().
    it "Puts the error on Name for two Skill Categories with the same name under the same parent" do
      parent = create(:dossier_skill_category, name: "Languages")
      create(:dossier_skill_category, name: "Retail", parent: parent)
      lose_the_race
      duplicate = build(:dossier_skill_category, name: "retail", parent: parent)

      expect(duplicate.save).to be(false)
      expect(duplicate.errors.added?(:name, :taken)).to be(true)
    end

    it "Matches the index by the constraint on the ERROR line, not by a name the user typed into the value" do
      record = build(:event_type)
      allow(record).to receive(:create_or_update).and_raise(ActiveRecord::RecordNotUnique,
        %(PG::UniqueViolation: ERROR:  duplicate key value violates unique constraint "index_event_types_on_lower_name"\n) +
        %(DETAIL:  Key (lower(name::text))=("index_event_types_on_icon") already exists.))

      expect(record.save).to be(false)
      expect(record.errors.added?(:name, :taken)).to be(true)
      expect(record.errors.added?(:icon, :taken)).to be(false)
    end

    it "Does the same for Dossier's reference data (Industries)" do
      create(:dossier_industry, name: "Retail")
      lose_the_race
      duplicate = build(:dossier_industry, name: "retail")

      expect(duplicate.save).to be(false)
      expect(duplicate.errors.added?(:name, :taken)).to be(true)
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    # The form has no slug field, so a slug clash is shown on the field the slug is made from.
    it "Puts a slug clash on the field the slug comes from: Name for a Cuisine, Title for a Guide Page, Name for a Skill" do
      { build(:cuisine) => [ "index_cuisines_on_slug", :name ],
        build(:guide_page) => [ "index_guide_pages_on_slug", :title ],
        build(:dossier_skill) => [ "index_dossier_skills_on_slug", :name ] }.each do |record, (index, field)|
        allow(record).to receive(:create_or_update)
          .and_raise(ActiveRecord::RecordNotUnique, %(PG::UniqueViolation: duplicate key value violates unique constraint "#{index}"))

        expect(record.save).to be(false)
        expect(record.errors.added?(field, :taken)).to be(true), record.class.name
      end
    end

    it "Leaves an outer transaction usable after the caught error" do
      create(:cuisine, name: "thai")
      lose_the_race

      Cuisine.transaction do
        expect(build(:cuisine, name: "Thai").save).to be(false)
        expect(Cuisine.count).to eq(1)
      end
    end

    it "Is included in each of the seven reference-data models and in every Dossier named reference-data model" do
      models = [ BlogCategory, Cuisine, EventType, FoodType, Language, GuidePage, SocialMediaPlatform,
                 Dossier::CredentialType, Dossier::EmploymentType, Dossier::Industry, Dossier::Organisation,
                 Dossier::Role, Dossier::Skill, Dossier::SkillCategory ]

      expect(models.reject { |model| model.include?(described_class) }).to be_empty
    end
  end
end
