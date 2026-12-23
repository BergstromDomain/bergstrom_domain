# db/migrate/20261223205211_create_solid_cache_tables.rb
# Go-live item D2 (Option B, Nik 2026-12-24): production keeps Rails.cache (Solid Cache) in the app's own
# database instead of a separate one, so there is one database to create, back up and restore.
# The tables are exactly the solid_cache 1.0.10 install template (db/cache_schema.rb in the gem);
# new and empty, so the running version is unaffected, and create_table reverses cleanly.
class CreateSolidCacheTables < ActiveRecord::Migration[8.1]
  def change
    create_table "solid_cache_entries" do |t|
      t.binary "key", limit: 1024, null: false
      t.binary "value", limit: 536870912, null: false
      t.datetime "created_at", null: false
      t.integer "key_hash", limit: 8, null: false
      t.integer "byte_size", limit: 4, null: false
      t.index [ "byte_size" ], name: "index_solid_cache_entries_on_byte_size"
      t.index [ "key_hash", "byte_size" ], name: "index_solid_cache_entries_on_key_hash_and_byte_size"
      t.index [ "key_hash" ], name: "index_solid_cache_entries_on_key_hash", unique: true
    end
  end
end
