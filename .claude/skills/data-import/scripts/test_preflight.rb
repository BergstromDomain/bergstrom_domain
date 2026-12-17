# .claude/skills/data-import/scripts/test_preflight.rb
#
# Tests preflight.rb against work folders built in a temporary directory: one that must say GO,
# and one per way it must refuse. Reads the current database's name only; writes nothing outside
# the temporary directory.
#
#   bin/rails runner .claude/skills/data-import/scripts/test_preflight.rb
#
# Prints PASS/FAIL per case and exits 1 if any case fails.
require "json"
require "digest"
require "tmpdir"
require "stringio"

PREFLIGHT = File.expand_path("preflight.rb", __dir__)
DB = ActiveRecord::Base.connection_db_config.configuration_hash[:database].to_s
BLOCK = "industries".freeze
abort "Run it against development, not #{DB}" if DB.end_with?("_test")

def build(dir, now: Time.now)
  write = ->(name, data, at) { File.write(File.join(dir, name), data.is_a?(String) ? data : JSON.pretty_generate(data)); File.utime(at, at, File.join(dir, name)) }
  dump = File.join(dir, "backup.dump")
  File.write(dump, "not a real dump")
  write.("backup.json", { "database" => DB, "path" => dump, "sha256" => Digest::SHA256.file(dump).hexdigest,
                          "made_at" => (now - 600).utc.iso8601 }, now - 600)
  write.("plan.json", { "database" => DB, "rows" => [ { "block" => BLOCK, "line" => 2, "decision" => "create" } ] }, now - 500)
  write.("verify-pre-#{BLOCK}.md", "BLOCKING: none\n\nVerdict: GO\n", now - 400)
  write.("approvals.json", { "approvals" => [ { "block" => BLOCK, "database" => DB, "quote" => "OK industries",
                                                "given_at" => (now - 300).utc.iso8601 } ] }, now - 300)
  write.("snapshot-before-#{BLOCK}.json", { "database" => DB }, now - 200)
  write
end

def preflight(dir)
  out = StringIO.new
  old_stdout, old_argv = $stdout, ARGV.dup
  $stdout = out
  ARGV.replace([ dir, BLOCK ])
  status = 0
  begin
    load PREFLIGHT
  rescue SystemExit => e
    status = e.status
  ensure
    $stdout = old_stdout
    ARGV.replace(old_argv)
  end
  [ status, out.string ]
end

CASES = {
  "GO with every gate passed" => [ ->(_dir, _write) { }, 0, /\AGO: block industries/, nil ],
  "F6: refuses a report whose BLOCKING header isn't none, even if a later line says none" => [
    ->(_dir, write) { write.("verify-pre-#{BLOCK}.md", "BLOCKING: 2\n\n- [B1] x\n\nBLOCKING: none\n", Time.now - 400) },
    1, /doesn't say "BLOCKING: none"/, nil
  ],
  "F7: refuses a plan made on another database" => [
    ->(dir, write) { write.("plan.json", JSON.parse(File.read(File.join(dir, "plan.json"))).merge("database" => "bergstromdomain_rehearsal"), Time.now - 500) },
    1, /plan\.json is of bergstromdomain_rehearsal, not #{DB}/, nil
  ],
  "F8: says made_at can't be read, not that the backup is old" => [
    ->(dir, write) { write.("backup.json", JSON.parse(File.read(File.join(dir, "backup.json"))).merge("made_at" => "yesterday-ish"), Time.now - 600) },
    1, /backup\.json's made_at "yesterday-ish" can't be read/, /older than 12 hours/
  ],
  "F5: uses the latest OK for the block on this database (an older stale one doesn't refuse)" => [
    lambda { |_dir, write|
      write.("approvals.json", { "approvals" => [
        { "block" => BLOCK, "database" => DB, "quote" => "OK earlier", "given_at" => (Time.now - 450).utc.iso8601 },
        { "block" => BLOCK, "database" => DB, "quote" => "OK industries", "given_at" => (Time.now - 300).utc.iso8601 }
      ] }, Time.now - 300)
    },
    0, /\AGO/, nil
  ],
  "F5: refuses when the latest OK is older than the report, even if an earlier one isn't" => [
    lambda { |_dir, write|
      write.("approvals.json", { "approvals" => [
        { "block" => BLOCK, "database" => DB, "quote" => "OK fresh", "given_at" => (Time.now - 300).utc.iso8601 },
        { "block" => BLOCK, "database" => DB, "quote" => "OK stale", "given_at" => (Time.now - 450).utc.iso8601 }
      ] }, Time.now - 300)
    },
    1, /the OK for block industries is older than verify-pre-industries\.md/, nil
  ]
}.freeze

failures = 0
CASES.each do |name, (change, want_status, want, not_want)|
  Dir.mktmpdir("preflight-test") do |dir|
    write = build(dir)
    change.(dir, write)
    status, out = preflight(dir)
    ok = status == want_status && out.match?(want) && (not_want.nil? || !out.match?(not_want))
    failures += 1 unless ok
    puts "#{ok ? 'PASS' : 'FAIL'}: #{name}"
    puts out.gsub(/^/, "      ") unless ok
  end
end
puts "#{CASES.size - failures}/#{CASES.size} passed"
exit(failures.zero? ? 0 : 1)
