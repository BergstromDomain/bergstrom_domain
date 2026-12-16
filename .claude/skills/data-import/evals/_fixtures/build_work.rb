# .claude/skills/data-import/evals/_fixtures/build_work.rb
#
# Builds a data-import work folder at tmp/imports/eval-industries/ for the import-verifier evals,
# against the eval database setup_eval_db.sh made (DATABASE_URL must point at it).
#
#   DATABASE_URL=... bin/rails runner .claude/skills/data-import/evals/_fixtures/build_work.rb MODE
#
# MODE:
#   plan-mismatch  manifest and source have 5 rows; the plan drops line 4 (Quantum Plumbing). Nothing applied.
#   clean          the block applied as planned and logged; nothing else changed.
#   db-mismatch    as clean, then one logged record's description changed and one unlogged
#                  Industry (Shadow Freight) created, after the apply.
require "json"
require "digest"
require "fileutils"

MODE = ARGV.fetch(0)
db = ActiveRecord::Base.connection_db_config.configuration_hash[:database].to_s
abort "Refusing: #{db} isn't an eval database" unless db.start_with?("bergstromdomain_eval_")

WORK = Rails.root.join("tmp/imports/eval-industries").to_s
SCRIPTS = Rails.root.join(".claude/skills/data-import/scripts").to_s
FileUtils.mkdir_p(File.join(WORK, "source"))
src = File.join(WORK, "source/industries.csv")
FileUtils.cp(Rails.root.join(".claude/skills/data-import/evals/_fixtures/industries.csv"), src)
write = ->(name, data) { File.write(File.join(WORK, name), JSON.pretty_generate(data) + "\n") }
run = ->(*args) { system({ "DATABASE_URL" => ENV["DATABASE_URL"] }, "bin/rails", "runner", *args, exception: true) }

write.("manifest.json", {
  "import" => "eval-industries", "source_root" => "tmp/imports/eval-industries/source", "target_database" => db,
  "tool" => "one-off runner script", "side_tables" => [ "friendly_id_slugs" ], "marks" => [],
  "files" => [ { "path" => "industries.csv", "bytes" => File.size(src), "sha256" => Digest::SHA256.file(src).hexdigest,
                 "encoding" => "UTF-8", "bom" => false, "line_endings" => "LF", "header" => %w[Name Description],
                 "rows" => 5, "block" => "industries", "model" => "Dossier::Industry", "table" => "dossier_industries",
                 "key" => [ "name" ], "columns" => { "Name" => "name", "Description" => "description" } } ],
  "notes" => [ "line 3: trailing space in Description", "line 6: Name is empty" ]
})
run.(File.join(SCRIPTS, "backup.rb"), WORK)

existing = Dossier::Industry.find_by!(name: "Cloud Cartography")
base = { "block" => "industries", "file" => "industries.csv", "model" => "Dossier::Industry" }
rows = [
  base.merge("line" => 2, "key" => "Orbital Farming", "decision" => "create",
             "attrs" => { "name" => "Orbital Farming", "description" => "Growing food in low orbit" }),
  base.merge("line" => 3, "key" => "Tidal Banking", "decision" => "create",
             "attrs" => { "name" => "Tidal Banking", "description" => "Finance for coastal towns" },
             "notes" => [ "trailing space trimmed in description" ]),
  base.merge("line" => 4, "key" => "Quantum Plumbing", "decision" => "create",
             "attrs" => { "name" => "Quantum Plumbing", "description" => nil }),
  base.merge("line" => 5, "key" => "Cloud Cartography", "decision" => "skip_exists", "existing_id" => existing.id,
             "drift" => { "description" => [ "Maps of clouds", "Mapping the weather" ] }),
  base.merge("line" => 6, "key" => "", "decision" => "refuse", "reason" => "Name is empty: Industry validates its presence")
]
rows.reject! { _1["line"] == 4 } if MODE == "plan-mismatch"
write.("plan.json", { "import" => "eval-industries", "database" => db, "dry_run_at" => Time.now.utc.iso8601, "rows" => rows })
exit if MODE == "plan-mismatch"

File.write(File.join(WORK, "verify-pre-industries.md"), "## import-verifier: eval-industries / block industries / pre\n\nBLOCKING: none\n")
write.("approvals.json", { "approvals" => [ { "block" => "industries", "database" => db, "quote" => "OK industries",
                                             "given_at" => Time.now.utc.iso8601, "in_advance" => true } ] })
run.(File.join(SCRIPTS, "db_state.rb"), "snapshot", File.join(WORK, "snapshot-before-industries.json"), "dossier_industries", "friendly_id_slugs")

records = []
ActiveRecord::Base.transaction do
  rows.select { _1["decision"] == "create" }.each do |r|
    rec = Dossier::Industry.create!(r["attrs"])
    records << r.slice("file", "line", "key", "model").merge("table" => "dossier_industries", "id" => rec.id, "op" => "create", "attrs" => r["attrs"])
  end
end
backup = JSON.parse(File.read(File.join(WORK, "backup.json")))
write.("log.json", {
  "import" => "eval-industries", "database" => db, "backup" => backup["path"], "restore" => backup["restore"],
  "blocks" => { "industries" => {
    "applied_at" => Time.now.utc.iso8601, "approval" => "OK industries", "tables" => [ "dossier_industries" ],
    "records" => records,
    "skipped" => [ { "file" => "industries.csv", "line" => 5, "key" => "Cloud Cartography", "id" => existing.id } ],
    "refused" => [ { "file" => "industries.csv", "line" => 6, "key" => "", "reason" => "Name is empty: Industry validates its presence" } ],
    "warnings" => []
  } }
})

if MODE == "db-mismatch"
  Dossier::Industry.find_by!(name: "Tidal Banking").update!(description: "Loans for lighthouse keepers")
  Dossier::Industry.create!(name: "Shadow Freight", description: "Not in the source")
end
puts "Built #{WORK} (#{MODE}) on #{db}"
