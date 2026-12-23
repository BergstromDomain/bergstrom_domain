# db/migrate/20261223205215_create_solid_cable_tables.rb
# Go-live item D2 (Option B, Nik 2026-12-24): production keeps Action Cable (Solid Cable) in the app's own
# database instead of a separate one, so there is one database to create, back up and restore.
# The tables are exactly the solid_cable 4.1.0 install template (db/cable_schema.rb in the gem);
# new and empty, so the running version is unaffected, and create_table reverses cleanly.
class CreateSolidCableTables < ActiveRecord::Migration[8.1]
  def change
    create_table "solid_cable_messages" do |t|
      t.binary "channel", limit: 1024, null: false
      t.binary "payload", limit: 536870912, null: false
      t.datetime "created_at", null: false
      t.integer "channel_hash", limit: 8, null: false
      t.index [ "channel_hash" ], name: "index_solid_cable_messages_on_channel_hash"
      t.index [ "created_at" ], name: "index_solid_cable_messages_on_created_at"
    end
  end
end
