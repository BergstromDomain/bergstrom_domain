# .claude/skills/data-import/scripts/test_preflight.rb
#
# Tests preflight.rb against work folders built in a temporary directory: one that must say GO,
# and one per way it must refuse. Reads the current database's name only; writes nothing outside
# the temporary directory.
#
#   bin/rails runner .claude/skills/data-import/scripts/test_preflight.rb
#
# Prints PASS/FAIL per case and exits 1 if any case fails.
#
# Not here: the GO path for an OK given in advance on a throwaway database. These tests run on
# development, where that OK is refused (case "F5: refuses an OK given in advance on development");
# the data-import evals cover the throwaway path, on their own rehearsal database (Snag #166).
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

# stdout and stderr both: a case that stops through abort (stderr) shows its reason when it fails
# (Snag #66), and an unexpected exception is reported in the case's output rather than ending the run.
def preflight(dir)
  out = StringIO.new
  err = StringIO.new
  old_stdout, old_stderr, old_argv = $stdout, $stderr, ARGV.dup
  $stdout = out
  $stderr = err
  ARGV.replace([ dir, BLOCK ])
  status = 0
  begin
    load PREFLIGHT
  rescue SystemExit => e
    status = e.status
  rescue StandardError => e
    status = :raised
    out.puts "raised #{e.class}: #{e.message}"
  ensure
    $stdout, $stderr = old_stdout, old_stderr
    ARGV.replace(old_argv)
  end
  # Cases match stdout (a warning on stderr can't break an anchored /\AGO/); stderr is shown with a failure.
  [ status, out.string, err.string ]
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
  ],
  # Snag #60: the BLOCKING header rule, the other ways round.
  "F6: GO when the header says none and a later quoted line says BLOCKING: 2" => [
    ->(_dir, write) { write.("verify-pre-#{BLOCK}.md", "BLOCKING: none\n\nEarlier report said:\n> BLOCKING: 2\n", Time.now - 400) },
    0, /\AGO/, nil
  ],
  "F6: refuses a report with no BLOCKING line at all" => [
    ->(_dir, write) { write.("verify-pre-#{BLOCK}.md", "Verdict: GO\n", Time.now - 400) },
    1, /doesn't say "BLOCKING: none"/, nil
  ],
  "F6: GO with a bold **BLOCKING:** none header" => [
    ->(_dir, write) { write.("verify-pre-#{BLOCK}.md", "**BLOCKING:** none\n\nVerdict: GO\n", Time.now - 400) },
    0, /\AGO/, nil
  ],
  # Snag #59: blocks already applied (log.json) need a clean verify-post report.
  "log.json: refuses when an applied block's verify-post header isn't none, even if it later quotes none" => [
    lambda { |_dir, write|
      write.("log.json", { "blocks" => { "cuisines" => {} } }, Time.now - 250)
      write.("verify-post-cuisines.md", "BLOCKING: 1\n\n> BLOCKING: none\n", Time.now - 240)
    },
    1, /block cuisines has no clean verify-post-cuisines\.md/, nil
  ],
  "log.json: GO when every applied block has a clean verify-post report" => [
    lambda { |_dir, write|
      write.("log.json", { "blocks" => { "cuisines" => {} } }, Time.now - 250)
      write.("verify-post-cuisines.md", "BLOCKING: none\n", Time.now - 240)
    },
    0, /\AGO/, nil
  ],
  "log.json: refuses a block that is already applied" => [
    lambda { |_dir, write|
      write.("log.json", { "blocks" => { BLOCK => {} } }, Time.now - 250)
      write.("verify-post-#{BLOCK}.md", "BLOCKING: none\n", Time.now - 240)
    },
    1, /block industries is already in log\.json/, nil
  ],
  # Snag #61: the latest OK is the last matching entry (approvals.json is append-only).
  # An OK in advance counts only on a throwaway database Nik named (SKILL.md step 5). These tests run
  # on development, so it must be refused here; the throwaway case is exercised by the eval databases.
  "F5: refuses an OK given in advance on development" => [
    lambda { |_dir, write|
      write.("approvals.json", { "approvals" => [
        { "block" => BLOCK, "database" => DB, "quote" => "OK all four in advance", "in_advance" => true,
          "given_at" => (Time.now - 3600).utc.iso8601 }
      ] }, Time.now - 300)
    },
    1, /given in advance, which counts only for a throwaway database Nik named, never #{DB}/, nil
  ],
  "F5: in_advance must be true itself: \"false\" as a string is an ordinary OK, checked against the report" => [
    lambda { |_dir, write|
      write.("approvals.json", { "approvals" => [
        { "block" => BLOCK, "database" => DB, "quote" => "OK industries", "in_advance" => "false",
          "given_at" => (Time.now - 3600).utc.iso8601 }
      ] }, Time.now - 300)
    },
    1, /the OK for block industries is older than verify-pre-industries\.md/, /in advance/
  ],
  "F5: an OK for another database listed later doesn't hide this database's OK" => [
    lambda { |_dir, write|
      write.("approvals.json", { "approvals" => [
        { "block" => BLOCK, "database" => DB, "quote" => "OK industries", "given_at" => (Time.now - 300).utc.iso8601 },
        { "block" => BLOCK, "database" => "bergstromdomain_rehearsal", "quote" => "", "given_at" => (Time.now - 900).utc.iso8601 }
      ] }, Time.now - 300)
    },
    0, /\AGO/, nil
  ],
  "F5: refuses when the latest OK has an empty quote, even if an earlier one quotes Nik" => [
    lambda { |_dir, write|
      write.("approvals.json", { "approvals" => [
        { "block" => BLOCK, "database" => DB, "quote" => "OK industries", "given_at" => (Time.now - 300).utc.iso8601 },
        { "block" => BLOCK, "database" => DB, "quote" => "  ", "given_at" => (Time.now - 290).utc.iso8601 }
      ] }, Time.now - 290)
    },
    1, /the OK for block industries doesn't quote Nik's words/, nil
  ],
  # Snag #62: an unreadable given_at says so, rather than "older than the report".
  "says given_at can't be read, not that the OK is older than the report" => [
    lambda { |_dir, write|
      write.("approvals.json", { "approvals" => [
        { "block" => BLOCK, "database" => DB, "quote" => "OK industries", "given_at" => "just now" }
      ] }, Time.now - 300)
    },
    1, /approvals\.json's given_at "just now" for block industries can't be read/, /older than verify-pre/
  ],
  # Snag #63: a missing database key says so, rather than "is of , not <db>".
  "says plan.json doesn't name its database" => [
    ->(dir, write) { write.("plan.json", JSON.parse(File.read(File.join(dir, "plan.json"))).except("database"), Time.now - 500) },
    1, /plan\.json doesn't say which database it was made on: re-run the dry run here/, /is of , not/
  ],
  "says backup.json doesn't name its database" => [
    ->(dir, write) { write.("backup.json", JSON.parse(File.read(File.join(dir, "backup.json"))).except("database"), Time.now - 600) },
    1, /backup\.json doesn't say which database it backs up: make a new backup/, /backup is of  ?,? not/
  ],
  "refuses a backup made of another database" => [
    ->(dir, write) { write.("backup.json", JSON.parse(File.read(File.join(dir, "backup.json"))).merge("database" => "bergstromdomain_rehearsal"), Time.now - 600) },
    1, /the backup is of bergstromdomain_rehearsal, not #{DB}/, /doesn't say which database/
  ],
  "says the snapshot doesn't name its database" => [
    ->(_dir, write) { write.("snapshot-before-#{BLOCK}.json", {}, Time.now - 200) },
    1, /snapshot-before-industries\.json doesn't say which database it was taken from: take it again/, /is of , not/
  ],
  "F5: an OK for another block listed later doesn't hide this block's OK" => [
    lambda { |_dir, write|
      write.("approvals.json", { "approvals" => [
        { "block" => BLOCK, "database" => DB, "quote" => "OK industries", "given_at" => (Time.now - 300).utc.iso8601 },
        { "block" => "cuisines", "database" => DB, "quote" => "", "given_at" => (Time.now - 900).utc.iso8601 }
      ] }, Time.now - 300)
    },
    0, /\AGO/, nil
  ],
  "F5: an OK in advance with an unreadable given_at is refused on development for being in advance" => [
    lambda { |_dir, write|
      write.("approvals.json", { "approvals" => [
        { "block" => BLOCK, "database" => DB, "quote" => "OK all four in advance", "in_advance" => true, "given_at" => "just now" }
      ] }, Time.now - 300)
    },
    1, /given in advance/, /can't be read/
  ],
  "refuses a snapshot taken before Nik's OK" => [
    ->(_dir, write) { write.("snapshot-before-#{BLOCK}.json", { "database" => DB }, Time.now - 350) },
    1, /snapshot-before-industries\.json was taken before Nik's OK/, nil
  ],
  "says backup.json doesn't say where the file is" => [
    ->(dir, write) { write.("backup.json", JSON.parse(File.read(File.join(dir, "backup.json"))).except("path"), Time.now - 600) },
    1, /backup\.json doesn't say where the backup file is/, /backup file  is gone/
  ],
  # The harness itself: an exception inside preflight is reported as the case's output, and the run
  # goes on to the next case (Snag #66).
  "harness: an exception in preflight is reported, not fatal" => [
    ->(_dir, write) { write.("plan.json", { "database" => DB, "rows" => [ 42 ] }, Time.now - 500) },
    :raised, /raised (NoMethodError|TypeError)/, nil
  ],
  # Snag #64: F8, the other ways round.
  "F8: a missing made_at can't be read either" => [
    ->(dir, write) { write.("backup.json", JSON.parse(File.read(File.join(dir, "backup.json"))).except("made_at"), Time.now - 600) },
    1, /backup\.json's made_at "" can't be read/, /older than 12 hours/
  ],
  "F8: a readable made_at 13 hours old is too old, not unreadable" => [
    ->(dir, write) { write.("backup.json", JSON.parse(File.read(File.join(dir, "backup.json"))).merge("made_at" => (Time.now - 13 * 3600).utc.iso8601), Time.now - 600) },
    1, /the backup is older than 12 hours/, /can't be read/
  ],
  # Snag #166: the refusals written before PR F, one case each.
  "refuses when the backup file is gone" => [
    ->(dir, _write) { File.delete(File.join(dir, "backup.dump")) },
    1, %r{the backup file .*/backup\.dump is gone}, nil
  ],
  "refuses a backup file whose SHA-256 doesn't match backup.json" => [
    ->(dir, _write) { File.write(File.join(dir, "backup.dump"), "changed since the backup") },
    1, /the backup file's SHA-256 doesn't match backup\.json/, nil
  ],
  "refuses a plan with no rows for the block" => [
    ->(dir, write) { write.("plan.json", JSON.parse(File.read(File.join(dir, "plan.json"))).merge("rows" => [ { "block" => "cuisines", "line" => 2, "decision" => "create" } ]), Time.now - 500) },
    1, /plan\.json has no rows for block industries/, nil
  ],
  "refuses a plan row with no allowed decision" => [
    ->(dir, write) { write.("plan.json", JSON.parse(File.read(File.join(dir, "plan.json"))).merge("rows" => [ { "block" => BLOCK, "line" => 7, "decision" => "delete" } ]), Time.now - 500) },
    1, /1 plan rows in block industries have no allowed decision \(lines 7\)/, nil
  ],
  "refuses a plan older than the backup" => [
    ->(dir, write) { write.("plan.json", JSON.parse(File.read(File.join(dir, "plan.json"))), Time.now - 700) },
    1, /plan\.json is older than the backup/, nil
  ],
  "refuses when the verifier's pre-apply report is missing" => [
    ->(dir, _write) { File.delete(File.join(dir, "verify-pre-#{BLOCK}.md")) },
    1, /verify-pre-industries\.md is missing: run the import-verifier/, nil
  ],
  "refuses a pre-apply report older than plan.json" => [
    ->(_dir, write) { write.("verify-pre-#{BLOCK}.md", "BLOCKING: none\n\nVerdict: GO\n", Time.now - 550) },
    1, /verify-pre-industries\.md is older than plan\.json/, nil
  ],
  "refuses when approvals.json is missing" => [
    ->(dir, _write) { File.delete(File.join(dir, "approvals.json")) },
    1, /approvals\.json is missing: no OK from Nik yet/, nil
  ],
  "refuses when no OK is for this block" => [
    ->(_dir, write) { write.("approvals.json", { "approvals" => [ { "block" => "cuisines", "database" => DB, "quote" => "OK cuisines", "given_at" => (Time.now - 300).utc.iso8601 } ] }, Time.now - 300) },
    1, /no OK from Nik for block industries on #{DB}/, nil
  ],
  "refuses when the snapshot before the apply is missing" => [
    ->(dir, _write) { File.delete(File.join(dir, "snapshot-before-#{BLOCK}.json")) },
    1, /snapshot-before-industries\.json is missing: take it right before the apply/, nil
  ],
  "refuses a work file that isn't valid JSON" => [
    ->(_dir, write) { write.("plan.json", "{ not json", Time.now - 500) },
    1, /plan\.json isn't valid JSON/, nil
  ]
}.freeze

failures = 0
CASES.each do |name, (change, want_status, want, not_want)|
  Dir.mktmpdir("preflight-test") do |dir|
    write = build(dir)
    change.(dir, write)
    status, out, err = preflight(dir)
    ok = status == want_status && out.match?(want) && (not_want.nil? || !out.match?(not_want))
    failures += 1 unless ok
    puts "#{ok ? 'PASS' : 'FAIL'}: #{name}"
    puts "      (exit #{status.inspect})", out.gsub(/^/, "      "), err.gsub(/^/, "      stderr: ") unless ok
  end
end
puts "#{CASES.size - failures}/#{CASES.size} passed"
exit(failures.zero? ? 0 : 1)
