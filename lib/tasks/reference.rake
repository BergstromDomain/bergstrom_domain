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
    begin
      ReferenceDataLoader.check_work_folder!(ENV["OUT"]) if ENV["OUT"].present?
      result = loader.run!
    rescue ReferenceDataLoader::Error => e
      ReferenceDataLoader.write(e.result, ENV["OUT"]) if e.result && ENV["OUT"].present?
      in_out = e.result&.log_blocks&.any? && ENV["OUT"].present?
      abort "Stopped: #{e.message}#{" (#{dry_run ? 'planned' : 'saved'} blocks are in OUT)" if in_out}"
    end

    result.rows.group_by { _1["block"] }.each do |block, rows|
      counts = rows.map { _1["decision"] }.tally.map { |decision, n| "#{decision} #{n}" }.join(", ")
      puts "#{block}: #{counts}"
      rows.select { _1["decision"] == "refuse" }.each { puts "  refused #{_1['file']} line #{_1['line']}: #{_1['reason']}" }
      rows.select { _1["drift"] }.each { puts "  drift #{_1['file']} line #{_1['line']} (#{_1['key']}): #{_1['drift'].keys.join(', ')}" }
    end
    result.warnings.each { puts "  warning #{_1}" }
    if ENV["OUT"].present?
      ReferenceDataLoader.write(result, ENV["OUT"])
      puts "Wrote #{ENV['OUT']}"
    end
    puts "(dry run: nothing saved)" if dry_run
  end
end
