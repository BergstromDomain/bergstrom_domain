# lib/tasks/reference.rake

namespace :reference do
  desc "Load the reference-data CSVs (docs/reference-data/<app>/) as an admin: reference:load[APP,EMAIL] " \
       "with APP chronicle, cookbook, dossier, occasions or all; DIR= another source folder; " \
       "DRY_RUN=1 plans without saving; OUT= writes plan.json (dry run) or log.json"
  task :load, [ :app, :email ] => :environment do |_task, args|
    abort "Usage: bin/rails 'reference:load[APP,EMAIL]'" if args[:app].blank? || args[:email].blank?

    dry_run = ENV["DRY_RUN"].present?
    loader = ReferenceDataLoader.new(app: args[:app], email: args[:email], dir: ENV["DIR"].presence || ReferenceDataLoader::DEFAULT_DIR,
                                     dry_run: dry_run)
    # Writes OUT and warns about saved blocks with no approval (Snag #20). If OUT can't be written,
    # stops saying so, and names the blocks that were saved but not logged (Snag #21).
    write_out = lambda do |result, stopped = nil|
      ReferenceDataLoader.write(result, ENV["OUT"])
      ReferenceDataLoader.unapproved_blocks(result, ENV["OUT"]).each do |block|
        puts "  warning #{block}: no approval for #{ReferenceDataLoader.database} in approvals.json (logged as null)"
      end
    rescue SystemCallError, JSON::ParserError => write_error # JSON: a work file changed during the run
      saved = result.dry_run? ? [] : result.log_blocks.map(&:first)
      note = "#{result.dry_run? ? 'plan' : 'log'} not written: #{write_error.message}"
      note += "; saved and not logged: #{saved.join(', ')}" if saved.any?
      abort [ stopped, "(#{note})" ].compact.join(" ")
    end

    begin
      ReferenceDataLoader.check_work_folder!(ENV["OUT"], dry_run: dry_run) if ENV["OUT"].present?
      result = loader.run!
    rescue ReferenceDataLoader::Error => e
      stopped = "Stopped: #{e.message}"
      write_out.call(e.result, stopped) if e.result && ENV["OUT"].present?
      in_out = e.result&.log_blocks&.any? && ENV["OUT"].present?
      abort "#{stopped}#{" (#{dry_run ? 'planned' : 'saved'} blocks are in OUT)" if in_out}"
    end

    result.rows.group_by { _1["block"] }.each do |block, rows|
      counts = rows.map { _1["decision"] }.tally.map { |decision, n| "#{decision} #{n}" }.join(", ")
      puts "#{block}: #{counts}"
      rows.select { _1["decision"] == "refuse" }.each { puts "  refused #{_1['file']} line #{_1['line']}: #{_1['reason']}" }
      rows.select { _1["drift"] }.each { puts "  drift #{_1['file']} line #{_1['line']} (#{_1['key']}): #{_1['drift'].keys.join(', ')}" }
    end
    result.warnings.each { puts "  warning #{_1}" }
    if ENV["OUT"].present?
      write_out.call(result, dry_run ? "Planned, but" : "Loaded, but")
      puts "Wrote #{ENV['OUT']}"
    end
    puts "(dry run: nothing saved)" if dry_run
  end
end
