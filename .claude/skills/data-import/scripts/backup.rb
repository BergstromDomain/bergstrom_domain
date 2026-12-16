# .claude/skills/data-import/scripts/backup.rb
#
# Step 3 of the data-import routine: a pg_dump -Fc of the target database to
# tmp/backups/<db>-<timestamp>.dump (git-ignored), checked with pg_restore --list,
# recorded in WORK_DIR/backup.json with the restore command.
#
#   [DATABASE_URL=...] bin/rails runner .claude/skills/data-import/scripts/backup.rb WORK_DIR
#
# Refuses production (Nik runs PROD himself; the backup method is decided in
# deploy-readiness) and the shared test database. Exits non-zero on any failure:
# no backup.json is written then, and the routine must not apply.
require "json"
require "digest"
require "fileutils"
require "open3"

cfg = ActiveRecord::Base.connection_db_config.configuration_hash
db = cfg[:database].to_s
work = ARGV[0].to_s

abort "Refusing: production. Ask Nik for the PROD backup method; don't guess." if Rails.env.production?
abort "Refusing: #{db} is the shared test database." if Rails.env.test? || db.end_with?("_test")
abort "Usage: bin/rails runner #{__FILE__} WORK_DIR (an existing folder)" if work.empty? || !File.directory?(work)

dir = Rails.root.join("tmp/backups")
FileUtils.mkdir_p(dir)
stamp = Time.now.utc.strftime("%Y%m%dT%H%M%SZ")
path = dir.join("#{db}-#{stamp}.dump").to_s

conn = []
conn += [ "-h", cfg[:host].to_s ] if cfg[:host].present?
conn += [ "-p", cfg[:port].to_s ] if cfg[:port].present?
conn += [ "-U", cfg[:username].to_s ] if cfg[:username].present?
env = { "PGPASSWORD" => cfg[:password].to_s }

out, status = Open3.capture2e(env, "pg_dump", "-Fc", *conn, "-f", path, db)
unless status.success? && File.size?(path)
  File.delete(path) if File.exist?(path)
  abort "BACKUP FAILED (pg_dump exit #{status.exitstatus}): #{out.strip}\nNo backup.json written. Do not apply."
end

list, status = Open3.capture2e(env, "pg_restore", "--list", path)
abort "BACKUP UNREADABLE (pg_restore --list exit #{status.exitstatus}): #{list.strip}\nDo not apply." unless status.success?

version = Open3.capture2e("pg_dump", "--version").first.strip
restore = "pg_restore --clean --if-exists #{conn.join(' ')} -d #{db} #{path}".squeeze(" ")
record = {
  "database" => db,
  "rails_env" => Rails.env,
  "path" => path,
  "bytes" => File.size(path),
  "sha256" => Digest::SHA256.file(path).hexdigest,
  "made_at" => Time.now.utc.iso8601,
  "pg_dump" => version,
  "table_data_entries" => list.lines.count { _1.include?(" TABLE DATA ") },
  "restore" => restore
}
File.write(File.join(work, "backup.json"), JSON.pretty_generate(record) + "\n")
puts "Backup OK: #{path} (#{record['bytes']} bytes, #{record['table_data_entries']} tables)"
puts "Restore (Nik runs it, never Claude): #{restore}"
