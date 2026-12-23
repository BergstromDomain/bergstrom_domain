# spec/db/case_insensitive_unique_indexes_spec.rb
require "rails_helper"

# Each of these names is unique ignoring case in its model (uniqueness: { case_sensitive: false }), so
# the database enforces the same rule with a unique index on lower(<column>): two requests racing past
# the validation can't save "Thai" and "thai" (Snag #22, database-changes rule 5).
RSpec.describe "Case-insensitive unique indexes" do
  TABLES = {
    blog_category:         [ "blog_categories",        "name" ],
    cuisine:               [ "cuisines",               "name" ],
    event_type:            [ "event_types",            "name" ],
    food_type:             [ "food_types",             "name" ],
    language:              [ "languages",              "name" ],
    guide_page:            [ "guide_pages",            "title" ],
    social_media_platform: [ "social_media_platforms", "name" ]
  }.freeze

  def unique_index_on(table, expression)
    ActiveRecord::Base.connection.indexes(table).find { |index| index.unique && index.columns == expression }
  end

  # A copy of the record's row that differs only in the case of the name, with every other unique
  # column (slug, icon, code) made distinct, inserted past the model's validations.
  def insert_case_variant(record, table, column)
    row = record.attributes.except("id", "created_at", "updated_at")
    row[column] = record[column].swapcase
    %w[slug icon code].each { |key| row[key] = "#{row[key]}-other" if row.key?(key) && row[key] }
    record.class.insert!(row.merge("created_at" => Time.current, "updated_at" => Time.current))
  end

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    TABLES.each do |factory, (table, column)|
      it "Has a unique index on lower(#{column}) for #{table}" do
        expect(unique_index_on(table, "lower((#{column})::text)")).to be_present
      end
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    TABLES.each do |factory, (table, column)|
      it "Refuses a second #{table} row whose #{column} differs only in case, even past the validation" do
        record = create(factory)
        expect { insert_case_variant(record, table, column) }.to raise_error(ActiveRecord::RecordNotUnique)
      end
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    TABLES.each_value do |table, column|
      it "Leaves no case-sensitive unique index on #{table}.#{column}" do
        expect(unique_index_on(table, [ column ])).to be_nil
      end
    end
  end
end
