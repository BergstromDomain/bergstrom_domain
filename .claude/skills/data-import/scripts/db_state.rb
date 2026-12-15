# .claude/skills/data-import/scripts/db_state.rb
#
# Read-only view of the tables an import touches. Every query runs inside
# ActiveRecord::Base.while_preventing_writes and a READ ONLY transaction.
#
#   bin/rails runner .claude/skills/data-import/scripts/db_state.rb snapshot OUT.json TABLE...
#     The data-import skill, just before applying a block: every row of each
#     table (or, above ROW_LIMIT rows, an id → digest map) written to OUT.json.
#
#   bin/rails runner .claude/skills/data-import/scripts/db_state.rb diff BEFORE.json
#     The import-verifier, after the apply: the same tables now, compared with
#     BEFORE.json, printed as JSON to stdout (writes no file): per table the
#     created rows, the deleted rows and the changed rows with old → new values.
#
#   bin/rails runner .claude/skills/data-import/scripts/db_state.rb rows TABLE [ID...]
#     Current rows of TABLE (all, or the given ids) as JSON to stdout.
#
# Refuses the shared test database. Prefix DATABASE_URL=... to read another database.
require "json"
require "digest"

ROW_LIMIT = 5000

cfg = ActiveRecord::Base.connection_db_config.configuration_hash
db = cfg[:database].to_s
abort "Refusing: #{db} is the shared test database." if Rails.env.test? || db.end_with?("_test")

def read_only
  ActiveRecord::Base.while_preventing_writes do
    ActiveRecord::Base.transaction do
      ActiveRecord::Base.connection.execute("SET TRANSACTION READ ONLY")
      yield ActiveRecord::Base.connection
    end
  end
end

def table_rows(conn, table, ids = nil)
  abort "Unknown table #{table}" unless conn.table_exists?(table)
  abort "Table #{table} has no id column" unless conn.column_exists?(table, :id)
  sql = "SELECT * FROM #{conn.quote_table_name(table)}"
  sql += " WHERE id IN (#{ids.map { Integer(_1) }.join(',')})" if ids&.any?
  conn.select_all("#{sql} ORDER BY id").to_a.map { |r| r.transform_values { _1.nil? ? nil : _1.to_s } }
end

def state(conn, tables)
  tables.to_h do |t|
    rows = table_rows(conn, t)
    data = { "count" => rows.size }
    if rows.size <= ROW_LIMIT
      data["rows"] = rows.to_h { [ _1["id"], _1 ] }
    else
      data["digests"] = rows.to_h { [ _1["id"], Digest::SHA256.hexdigest(_1.to_json) ] }
    end
    [ t, data ]
  end
end

mode = ARGV.shift
case mode
when "snapshot"
  out = ARGV.shift
  abort "Usage: snapshot OUT.json TABLE..." if out.nil? || ARGV.empty?
  snap = read_only { |c| { "database" => db, "taken_at" => Time.now.utc.iso8601, "tables" => state(c, ARGV) } }
  File.write(out, JSON.pretty_generate(snap) + "\n")
  puts "Snapshot of #{db}: " + snap["tables"].map { |t, d| "#{t} #{d['count']}" }.join(", ") + " → #{out}"
when "diff"
  before = JSON.parse(File.read(ARGV.fetch(0) { abort "Usage: diff BEFORE.json" }))
  abort "BEFORE.json is from #{before['database']}, this is #{db}" unless before["database"] == db
  now = read_only { |c| state(c, before["tables"].keys) }
  report = { "database" => db, "before_taken_at" => before["taken_at"], "now" => Time.now.utc.iso8601, "tables" => {} }
  before["tables"].each do |t, b|
    a = now.fetch(t)
    old = b["rows"] || b["digests"]
    new = a["rows"] || a["digests"]
    digest_only = b["rows"].nil? || a["rows"].nil?
    created = (new.keys - old.keys).map { |id| digest_only ? { "id" => id } : new[id] }
    deleted = (old.keys - new.keys).map { |id| digest_only ? { "id" => id } : old[id] }
    changed = (old.keys & new.keys).filter_map do |id|
      next if old[id] == new[id]
      next { "id" => id, "changes" => "digest differs" } if digest_only
      { "id" => id, "changes" => (old[id].keys | new[id].keys).reject { old[id][_1] == new[id][_1] }.to_h { [ _1, [ old[id][_1], new[id][_1] ] ] } }
    end
    report["tables"][t] = { "count_before" => b["count"], "count_now" => a["count"],
                            "created" => created, "deleted" => deleted, "changed" => changed }
  end
  puts JSON.pretty_generate(report)
when "rows"
  table = ARGV.shift or abort "Usage: rows TABLE [ID...]"
  puts JSON.pretty_generate(read_only { |c| table_rows(c, table, ARGV) })
else
  abort "Usage: db_state.rb snapshot OUT.json TABLE... | diff BEFORE.json | rows TABLE [ID...]"
end
