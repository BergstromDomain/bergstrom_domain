# lib/tasks/snag.rake

# Snag from the terminal (Snag Block 6). Operator tools with no web page: Claude Code runs them against the
# development database; on production Nik runs them (Claude never runs production commands).
namespace :snag do
  desc "Report a snag as Claude Code: snag:report[SUMMARY,APP,KIND] DESCRIPTION_FILE=path " \
       "(APP an app key or core; KIND bug, new_feature or other, default bug; PRIORITY= critical, high, " \
       "medium or low, default medium; REPORTER_EMAIL= someone other than the first System Admin)"
  task :report, [ :summary, :app, :kind ] => :environment do |_task, args|
    file = ENV["DESCRIPTION_FILE"].to_s
    abort "Give the description in a file: DESCRIPTION_FILE=path (#{file.presence || 'not set'} can't be read)" unless File.file?(file)

    snag = SnagReportService.call(summary: args[:summary], app: args[:app], kind: args[:kind].presence || "bug",
                                  description: File.read(file), reporter_email: ENV["REPORTER_EMAIL"],
                                  priority: ENV["PRIORITY"].to_s.strip.downcase.presence || "medium")
    puts "Snag ##{snag.id} reported: #{Rails.application.routes.url_helpers.snag_snag_path(snag)}"
  rescue SnagReportService::Error => e
    abort "Not reported: #{e.message}"
  end

  desc "Make a snag of every open item in the *_ToDo*.md files: snag:import_todos " \
       "(DRY_RUN=1 plans without saving; OUT= writes plan.json or log.json; FILES= other files, " \
       "comma-separated; REPORTER_EMAIL= someone other than the first System Admin)"
  task import_todos: :environment do
    files = ENV["FILES"].present? ? ENV["FILES"].split(",").map(&:strip) : Dir.glob(Rails.root.join(SnagTodoImportService::DEFAULT_FILES)).sort
    service = SnagTodoImportService.new(paths: files, reporter_email: ENV["REPORTER_EMAIL"])
    dry_run = ENV["DRY_RUN"].present?

    begin
      rows = dry_run ? service.plan : service.apply!
    rescue SnagTodoImportService::Error, SnagReportService::Error, ActiveRecord::RecordInvalid, ActiveRecord::RecordNotUnique => e
      abort "Stopped, nothing saved: #{e.message}"
    end

    counts = rows.map { |row| row[:decision] }.tally
    if dry_run
      puts counts.map { |decision, n| "#{decision} #{n}" }.join(", ").presence || "nothing to import"
      rows.select { |row| row[:decision] == "refuse" }.each { |row| puts "  refused #{row[:file]} line #{row[:line]}: #{row[:reason]}" }
    else
      puts "created #{counts.fetch('create', 0)}, keys stored #{counts.fetch('update', 0)}, skipped #{counts.fetch('skip', 0)}"
    end
    key_verb = dry_run ? "key to store" : "key stored"
    rows.select { |row| row[:decision] == "update" }.each { |row| puts "  #{key_verb} #{row[:file]} line #{row[:line]}: #{row[:reason]}" }
    rows.select { |row| row[:decision] == "create" && row[:reason] }.each { |row| puts "  note #{row[:file]} line #{row[:line]}: #{row[:reason]}" }
    rows.select { |row| row[:decision] == "skip" }.each { |row| puts "  skipped #{row[:file]} line #{row[:line]}: #{row[:reason]}" }

    if ENV["OUT"].present?
      begin
        out = Pathname(ENV["OUT"])
        out.dirname.mkpath
        out.write(JSON.pretty_generate(dry_run: dry_run, written_at: Time.current.iso8601, rows: rows))
        puts "Wrote #{out}"
      rescue SystemCallError => e
        abort "#{dry_run ? 'Planned' : "#{counts.fetch('create', 0)} snags saved"}, but OUT could not be written: #{e.message}"
      end
    end
  end
end
