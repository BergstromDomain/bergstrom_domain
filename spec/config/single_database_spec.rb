# spec/config/single_database_spec.rb
require "rails_helper"

# Production keeps everything in one database (go-live item D2, Nik's Option B, 2026-12-24): the Solid
# Cache, Solid Queue and Solid Cable tables live in the app's own database, created by migrations, so
# there is one database to create, back up and restore. Production can't boot in the suite, so its
# settings are read from the files.
RSpec.describe "Single database" do
  def production_section(file)
    text = Rails.root.join(file).read
    text[/^production:\n(?:(?:  .*)?\n)*/]
  end

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Has the Solid Cache, Solid Queue and Solid Cable tables in the app's database" do
      tables = ActiveRecord::Base.connection.tables
      expect(tables).to include("solid_cache_entries", "solid_queue_jobs", "solid_queue_batches",
                                "solid_queue_recurring_tasks", "solid_cable_messages")
    end

    it "Reaches production's database on the host DB_HOST names" do
      expect(production_section("config/database.yml")).to include('host: <%= ENV.fetch("DB_HOST", "localhost") %>')
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Names no separate cache, queue or cable database in production" do
      expect(production_section("config/database.yml")).not_to match(/^\s+(cache|queue|cable):/)
      expect(production_section("config/cache.yml")).not_to include("database:")
      expect(production_section("config/cable.yml")).not_to include("connects_to")
      production_rb = Rails.root.join("config/environments/production.rb").read.lines.reject { _1.strip.start_with?("#") }.join
      expect(production_rb).not_to include("solid_queue.connects_to")
    end

    it "Keeps no separate schema files for the Solid databases" do
      expect(Dir[Rails.root.join("db/{cache,queue,cable}_schema.rb")]).to be_empty
    end
  end
end
