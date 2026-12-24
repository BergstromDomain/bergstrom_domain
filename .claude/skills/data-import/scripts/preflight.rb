# .claude/skills/data-import/scripts/preflight.rb
#
# The gate before applying one block (step 6 of the data-import routine). Prints
# GO, or REFUSED with every reason, and exits 1 then. Reads files and the current
# database name only; writes nothing.
#
#   [DATABASE_URL=...] bin/rails runner .claude/skills/data-import/scripts/preflight.rb WORK_DIR BLOCK
#
# GO needs, for this database:
#   - backup.json: a readable backup of this database, made in the last 12 hours,
#     its file present with the same SHA-256;
#   - plan.json: made on this database, rows for BLOCK, each with one allowed decision,
#     written after the backup;
#   - verify-pre-BLOCK.md: the import-verifier's report saying "BLOCKING: none",
#     written after plan.json;
#   - approvals.json: Nik's latest OK for BLOCK on this database, given after that report (an OK
#     with "in_advance": true skips that, and counts only on a throwaway database, never development);
#   - snapshot-before-BLOCK.json: taken from this database after the OK;
#   - log.json: BLOCK not applied yet, and every applied block has a
#     verify-post-<block>.md saying "BLOCKING: none".
require "json"
require "time"
require "digest"

DECISIONS = %w[create skip_exists update soft_delete refuse].freeze unless defined?(DECISIONS)
work, block = ARGV
abort "Usage: preflight.rb WORK_DIR BLOCK" if work.to_s.empty? || block.to_s.empty?

db = ActiveRecord::Base.connection_db_config.configuration_hash[:database].to_s
reasons = []
file = ->(name) { File.join(work, name) }
json = lambda do |name|
  JSON.parse(File.read(file.(name)))
rescue Errno::ENOENT
  reasons << "#{name} is missing"
  nil
rescue JSON::ParserError => e
  reasons << "#{name} isn't valid JSON (#{e.message.lines.first.strip})"
  nil
end
mtime = ->(name) { File.exist?(file.(name)) ? File.mtime(file.(name)) : nil }
# The report's header line, the first line starting with BLOCKING, must say none or 0. A later
# line (a quote, a finding) never counts.
says_no_blocking = lambda do |name|
  next false unless File.exist?(file.(name))

  header = File.foreach(file.(name)).find { _1.match?(/^\s*\**BLOCKING\b/i) }
  header.to_s.match?(/^\s*\**BLOCKING:?\**:?\s*(none|0)\b/i)
end

reasons << "the target is the shared test database" if Rails.env.test? || db.end_with?("_test")
reasons << "the target is production: Nik runs PROD imports himself" if Rails.env.production?

if (backup = json.("backup.json"))
  made = Time.iso8601(backup["made_at"].to_s) rescue nil
  if backup["database"].to_s.empty?
    reasons << "backup.json doesn't say which database it backs up: make a new backup"
  elsif backup["database"] != db
    reasons << "the backup is of #{backup['database']}, not #{db}"
  end
  if backup["path"].to_s.empty?
    reasons << "backup.json doesn't say where the backup file is: make a new backup"
  elsif !File.exist?(backup["path"])
    reasons << "the backup file #{backup['path']} is gone"
  end
  if backup["path"] && File.exist?(backup["path"]) && Digest::SHA256.file(backup["path"]).hexdigest != backup["sha256"]
    reasons << "the backup file's SHA-256 doesn't match backup.json"
  end
  if made.nil?
    reasons << %(backup.json's made_at "#{backup['made_at']}" can't be read: make a new backup)
  elsif made < Time.now - 12 * 3600
    reasons << "the backup is older than 12 hours: make a new one in this session"
  end
end

if (plan = json.("plan.json"))
  rows = Array(plan["rows"]).select { _1["block"].to_s == block }
  if plan["database"].to_s.empty?
    reasons << "plan.json doesn't say which database it was made on: re-run the dry run here"
  elsif plan["database"] != db
    reasons << "plan.json is of #{plan['database']}, not #{db}: re-run the dry run here"
  end
  reasons << "plan.json has no rows for block #{block}" if rows.empty?
  bad = rows.reject { DECISIONS.include?(_1["decision"]) }
  reasons << "#{bad.size} plan rows in block #{block} have no allowed decision (lines #{bad.map { _1['line'] }.join(', ')})" if bad.any?
  reasons << "plan.json is older than the backup: re-run the dry run after the backup" if mtime.("backup.json") && mtime.("plan.json") < mtime.("backup.json")
end

pre = "verify-pre-#{block}.md"
if !File.exist?(file.(pre))
  reasons << "#{pre} is missing: run the import-verifier before the apply"
elsif !says_no_blocking.(pre)
  reasons << "#{pre} doesn't say \"BLOCKING: none\""
elsif mtime.("plan.json") && mtime.(pre) < mtime.("plan.json")
  reasons << "#{pre} is older than plan.json: verify the current plan"
end

approvals = File.exist?(file.("approvals.json")) ? json.("approvals.json") : (reasons << "approvals.json is missing: no OK from Nik yet"; nil)
if approvals
  # The latest OK for this block on this database, the same rule reference:load logs. approvals.json
  # is append-only (each OK is added at the end, never edited), so the latest is the last matching
  # entry, not the one with the newest given_at: a later entry with an older given_at was still given
  # later, about a plan Nik saw then.
  ok = Array(approvals["approvals"]).reverse.find { _1["block"].to_s == block && _1["database"] == db }
  given = (Time.iso8601(ok["given_at"].to_s) rescue nil) if ok
  if ok.nil?
    reasons << "no OK from Nik for block #{block} on #{db}"
  elsif ok["quote"].to_s.strip.empty?
    reasons << "the OK for block #{block} doesn't quote Nik's words"
  elsif ok["in_advance"] == true && db.end_with?("_development")
    reasons << "the OK for block #{block} was given in advance, which counts only for a throwaway database Nik named, never #{db}"
  elsif ok["in_advance"] == true
    nil # an OK in advance (a throwaway database Nik named) isn't tied to one report
  elsif given.nil?
    reasons << %(approvals.json's given_at "#{ok['given_at']}" for block #{block} can't be read: record the OK's time)
  elsif mtime.(pre) && given < mtime.(pre).utc.floor
    reasons << "the OK for block #{block} is older than #{pre}: show Nik the verified plan and ask again"
  end
end

snap_name = "snapshot-before-#{block}.json"
if (snap = File.exist?(file.(snap_name)) ? json.(snap_name) : (reasons << "#{snap_name} is missing: take it right before the apply"; nil))
  if snap["database"].to_s.empty?
    reasons << "#{snap_name} doesn't say which database it was taken from: take it again"
  elsif snap["database"] != db
    reasons << "#{snap_name} is of #{snap['database']}, not #{db}"
  end
  if given && ok["in_advance"] != true && mtime.(snap_name) < given.floor
    reasons << "#{snap_name} was taken before Nik's OK: take it again right before the apply"
  end
end

if File.exist?(file.("log.json")) && (log = json.("log.json"))
  applied = (log["blocks"] || {}).keys
  reasons << "block #{block} is already in log.json" if applied.include?(block)
  applied.each do |b|
    reasons << "block #{b} has no clean verify-post-#{b}.md: stop and point Nik to the backup" unless says_no_blocking.("verify-post-#{b}.md")
  end
end

if reasons.empty?
  puts "GO: block #{block} on #{db}"
else
  puts "REFUSED: block #{block} on #{db}"
  reasons.each { puts "  - #{_1}" }
  exit 1
end
