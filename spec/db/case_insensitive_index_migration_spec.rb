# spec/db/case_insensitive_index_migration_spec.rb
require "rails_helper"
require Rails.root.join("db/migrate/20261223214041_make_reference_name_indexes_case_insensitive")

# The migration that made the reference-data name indexes case-insensitive stops, naming the rows,
# when a table already holds names that differ only in case, rather than changing data (Snag #151).
# The index it adds is dropped inside the example's transaction so the duplicates can be inserted;
# the transaction rolls both back.
RSpec.describe MakeReferenceNameIndexesCaseInsensitive do
  let(:connection) { ActiveRecord::Base.connection }

  def check_cuisines
    described_class.new.send(:refuse_case_duplicates, :cuisines, :name)
  end

  def insert_cuisine(name)
    Cuisine.insert!({ name: name, description: "Rice.", flag: "🇹🇭", slug: name.downcase + "-#{SecureRandom.hex(3)}",
                      created_at: Time.current, updated_at: Time.current })
  end

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Stops, naming the rows, when cuisines has names that differ only in case" do
      connection.remove_index :cuisines, name: "index_cuisines_on_lower_name"
      insert_cuisine("Thai")
      insert_cuisine("thai")

      expect { check_cuisines }.to raise_error(RuntimeError,
        "cuisines.name has names that differ only in case: Thai, thai. Rename or merge them, then migrate again.")
    end
  end

  # 3) Alternative Paths ───────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Lets a table with no case duplicates through" do
      insert_cuisine("Thai")
      insert_cuisine("Lao")

      expect { check_cuisines }.not_to raise_error
    end
  end
end
