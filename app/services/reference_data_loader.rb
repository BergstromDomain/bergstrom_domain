# app/services/reference_data_loader.rb
require "csv"

# Loads the reference-data CSVs in docs/reference-data/<app>/ (or a copy of them in a
# data-import work folder) through the models: find-or-create by key, never update, never
# delete. Each app is one block in its own transaction; a dry run is the same run rolled back.
# A row the model or the column mapping rejects is refused with its file and line, and the
# rest of the block still loads. Runs as an active admin, named by email.
#
#   result = ReferenceDataLoader.new(app: "cookbook", email: "admin@…", dry_run: true).run!
#   ReferenceDataLoader.write(result, "tmp/imports/<name>/plan.json")
#
# The rows follow the data-import skill's plan.json and log.json formats
# (.claude/skills/data-import/references/formats.md).
class ReferenceDataLoader
  class Error < StandardError
    attr_reader :result

    def initialize(message, result = nil)
      super(message)
      @result = result
    end
  end

  Source = Data.define(:block, :file, :model_name, :columns, :key) do
    def path = "#{block}/#{file}"
    def model = model_name.constantize
  end

  DEFAULT_DIR = Rails.root.join("docs/reference-data")
  IMPORT = "reference-load".freeze
  INTEGERS = %i[position].freeze
  YES_NO = %i[training permanent personal career_break].freeze
  NAME = %i[name].freeze

  def self.source(block, file, model_name, key: NAME, **columns) = Source.new(block, file, model_name, columns.freeze, key)

  SOURCES = [
    source("chronicle", "blog_categories.csv", "BlogCategory", "Name" => :name, "Icon" => :icon, "Description" => :description),
    source("cookbook", "cuisines.csv", "Cuisine", "Name" => :name, "Flag" => :flag, "Description" => :description),
    source("cookbook", "food_types.csv", "FoodType", "Name" => :name, "Icon" => :icon, "Description" => :description),
    source("cookbook", "languages.csv", "Language", "Name" => :name, "Code" => :code, "Flag" => :flag),
    source("dossier", "credential_types.csv", "Dossier::CredentialType",
           "Name" => :name, "Sort Order" => :position, "Training" => :training, "Description" => :description),
    source("dossier", "employment_types.csv", "Dossier::EmploymentType",
           "Name" => :name, "Permanent" => :permanent, "Personal" => :personal, "Career Break" => :career_break,
           "Description" => :description),
    source("dossier", "industries.csv", "Dossier::Industry", "Name" => :name, "Description" => :description),
    source("dossier", "locations.csv", "Dossier::Location",
           "City" => :city, "Country" => :country, "Description" => :description, key: %i[city country]),
    source("dossier", "roles.csv", "Dossier::Role", "Name" => :name, "Description" => :description),
    source("occasions", "event_types.csv", "EventType", "Name" => :name, "Icon" => :icon, "Description" => :description),
    source("occasions", "social_media_platforms.csv", "SocialMediaPlatform",
           "Name" => :name, "URL" => :url, "Logo Filename" => :logo)
  ].freeze
  APPS = SOURCES.map(&:block).uniq.freeze

  # What a run did (or, on a dry run, would do): one row per source data row, in source order.
  class Result
    attr_reader :rows

    def initialize(dry_run:)
      @dry_run = dry_run
      @rows = []
      @blocks = {}
    end

    def dry_run? = @dry_run
    def refused = rows.select { _1["decision"] == "refuse" }
    def warnings = @blocks.values.flat_map { _1[:warnings] }

    def add(block, rows, warnings:, tables:)
      @rows.concat(rows)
      @blocks[block] = { warnings: warnings, tables: tables, applied_at: Time.current.utc.iso8601 }
    end

    def to_plan(import = IMPORT)
      { "import" => import, "database" => ReferenceDataLoader.database, "dry_run_at" => Time.current.utc.iso8601, "rows" => rows }
    end

    def log_blocks
      @blocks.to_h do |block, info|
        mine = rows.select { _1["block"] == block }
        [ block, {
          "applied_at" => info[:applied_at], "tables" => info[:tables],
          "records" => mine.flat_map { records_for(_1) },
          "skipped" => mine.select { _1["decision"] == "skip_exists" }
                           .map { _1.slice("file", "line", "key").merge("id" => _1["existing_id"]) },
          "refused" => mine.select { _1["decision"] == "refuse" }.map { _1.slice("file", "line", "key", "reason") },
          "warnings" => info[:warnings]
        } ]
      end
    end

    private

    def records_for(row)
      return [] unless row["decision"] == "create"

      base = row.slice("file", "line", "key", "model", "table", "id")
      records = [ base.merge("op" => "create", "attrs" => row["attrs"].except("logo")) ]
      records << base.merge("op" => "attach", "attrs" => { "name" => "logo", "filename" => row["attrs"]["logo"] }) if row["attached"]
      records
    end
  end

  def self.database = ActiveRecord::Base.connection.current_database

  # Writes a dry run as plan.json, a real run as log.json: merged into an existing log, with the
  # import's name, the backup and the approval taken from manifest.json, backup.json and
  # approvals.json beside it when present.
  def self.write(result, path)
    path = Pathname(path)
    import = read_json(path.dirname.join("manifest.json"))["import"] || IMPORT
    data = result.dry_run? ? result.to_plan(import) : log_for(result, path, import)
    path.dirname.mkpath
    path.write(JSON.pretty_generate(data) + "\n")
  end

  def self.log_for(result, path, import)
    log = path.exist? ? JSON.parse(path.read) : {}
    backup = read_json(path.dirname.join("backup.json"))
    approvals = read_json(path.dirname.join("approvals.json")).fetch("approvals", [])
    blocks = result.log_blocks.to_h do |block, data|
      approval = approvals.reverse.find { _1["block"] == block && _1["database"] == database }
      [ block, { "approval" => approval&.fetch("quote") }.merge(data) ]
    end
    log.merge("import" => import, "database" => database,
              "backup" => backup["path"] || log["backup"], "restore" => backup["restore"] || log["restore"],
              "blocks" => log.fetch("blocks", {}).merge(blocks))
  end

  def self.read_json(path) = path.exist? ? JSON.parse(path.read) : {}

  WORK_FILES = %w[manifest.json backup.json approvals.json log.json].freeze

  # Run before run!: write reads these after the commit, when a file it can't parse would
  # leave the saved blocks out of log.json. A real run also merges into OUT itself, whatever its
  # name (log-2.json), so OUT is checked like log.json; a dry run's OUT is overwritten, not read.
  # Returns nil, or raises Error naming the file.
  def self.check_work_folder!(path, dry_run: false)
    path = Pathname(path)
    files = WORK_FILES.map { [ _1, path.dirname.join(_1) ] }
    files << [ path.basename.to_s, path ] unless dry_run || WORK_FILES.include?(path.basename.to_s)
    files.each do |name, file|
      data = read_json(file)
      raise Error, "#{name}: must be a JSON object" unless data.is_a?(Hash)
      check_work_file!(WORK_FILES.include?(name) ? name : "log.json", data, label: name)
    rescue JSON::ParserError => e
      raise Error, "#{name}: can't be read (#{e.message.lines.first.strip})"
    end
    nil
  end

  # The blocks logged in OUT with no approval for this database (an approval without "block" or
  # "database", or with a typo in either, matches nothing), or with an empty quote. The rake task warns about each one.
  def self.unapproved_blocks(result, path)
    return [] if result.dry_run? || !Pathname(path).exist?

    logged = JSON.parse(Pathname(path).read).fetch("blocks", {})
    result.log_blocks.map(&:first).select { logged.dig(_1, "approval").blank? }
  end

  def self.check_work_file!(name, data, label: name)
    case name
    when "approvals.json"
      approvals = data.fetch("approvals", [])
      return if approvals.is_a?(Array) && approvals.all? { _1.is_a?(Hash) && _1["quote"].is_a?(String) }

      raise Error, %(#{label}: "approvals" must be a list of objects, each with a "quote")
    when "log.json"
      raise Error, %(#{label}: "blocks" must be an object) unless data.fetch("blocks", {}).is_a?(Hash)
    end
  end

  def initialize(app:, email:, dir: DEFAULT_DIR, dry_run: false)
    @app = app.to_s
    @email = email.to_s
    @dir = Pathname(dir)
    @dry_run = dry_run
  end

  def run!
    authorise!
    sources = sources_for(@app)
    parsed = sources.to_h { [ _1, read(_1) ] }
    result = Result.new(dry_run: @dry_run)
    sources.group_by(&:block).each { |block, block_sources| load_block(block, block_sources, parsed, result) }
    result
  end

  private

  def authorise!
    user = User.find_by(email_address: @email.strip.downcase)
    raise Error, %(No user with the email "#{@email}") if user.nil?
    raise Error, "#{user.email_address} is not active (#{user.status})" unless user.active?
    raise Error, "#{user.email_address} is not an admin (#{user.role})" unless user.can_administer?
  end

  def sources_for(app)
    return SOURCES if app == "all"
    raise Error, %(Unknown app "#{app}": #{APPS.join(', ')} or all) unless APPS.include?(app)

    SOURCES.select { _1.block == app }
  end

  # [[physical line, cells]] for each data row; stops the whole run on a file it can't use.
  def read(source)
    file = @dir.join(source.path)
    raise Error, "#{source.path}: file not found in #{@dir}" unless file.file?

    csv = CSV.new(File.read(file, encoding: "bom|utf-8"), skip_blanks: false)
    header = csv.shift.to_a.map { _1.to_s.strip }
    check_header!(source, header)
    rows = []
    last = csv.lineno
    csv.each do |cells|
      line = last + 1
      last = csv.lineno
      rows << [ line, header, cells ] unless cells.all? { _1.to_s.strip.empty? }
    end
    rows
  rescue CSV::MalformedCSVError, ArgumentError, Encoding::InvalidByteSequenceError => e
    raise Error, "#{source.path}: can't be read (#{e.message})"
  end

  def check_header!(source, header)
    expected = source.columns.keys
    return if header.sort == expected.sort

    unexpected = (header - expected).map(&:inspect).join(", ")
    missing = (expected - header).map(&:inspect).join(", ")
    raise Error, "#{source.path}: header has unexpected #{unexpected.presence || 'nothing'} and lacks " \
                 "#{missing.presence || 'nothing'} (expected #{expected.join(', ')})"
  end

  # An error while loading rolls the block back. An error after that (the commit, or an
  # after_commit step such as a logo upload) may come after the rows were saved, so the
  # database decides which message is true, and a saved block stays in the result.
  def load_block(block, sources, parsed, result)
    rows = []
    warnings = []
    tables = sources.map { _1.model.table_name }
    begin
      ActiveRecord::Base.transaction(requires_new: true) do
        load_files(block, sources, parsed, rows, warnings, result)
        raise ActiveRecord::Rollback if @dry_run
      end
    rescue Error
      raise
    rescue StandardError => e
      after_commit_failed!(block, rows, warnings, tables, result, e)
    end
    rows.each { _1.delete("attached") } if @dry_run
    result.add(block, rows, warnings: warnings, tables: tables)
  end

  def load_files(block, sources, parsed, rows, warnings, result)
    sources.each { |source| rows.concat(load_file(source, parsed.fetch(source), warnings)) }
  rescue StandardError => e
    raise Error.new("#{block}: nothing saved (#{e.class}: #{e.message})", result)
  end

  def after_commit_failed!(block, rows, warnings, tables, result, error)
    cause = "#{error.class}: #{error.message}"
    saved, missing = check_saved(rows)
  rescue StandardError => e
    raise Error.new("#{block}: unknown whether saved (#{cause}; the check failed: #{e.class}: #{e.message})", result)
  else
    raise Error.new("#{block}: nothing saved (#{cause})", result) unless saved

    missing.each do |row|
      row.delete("attached")
      (row["notes"] ||= []) << "logo not uploaded"
      warnings << "#{row['file']} line #{row['line']}: logo not uploaded"
    end
    result.add(block, rows, warnings: warnings, tables: tables)
    logos = missing.map { "#{_1['file']} line #{_1['line']}" }
    raise Error.new("#{block}: saved, but a step after the commit failed (#{cause})" \
                    "#{"; logo not uploaded: #{logos.join(', ')}" if logos.any?}", result)
  end

  # [whether any created row is in the database, the rows whose logo file isn't in storage]
  def check_saved(rows)
    created = rows.select { _1["id"] && _1["model"].constantize.exists?(_1["id"]) }
    missing = created.select do |row|
      next false unless row["attached"]

      blob = row["model"].constantize.find(row["id"]).logo.blob
      blob.nil? || !blob.service.exist?(blob.key)
    end
    [ created.any?, missing ]
  end

  def load_file(source, data_rows, warnings)
    seen = {}
    data_rows.map do |line, header, cells|
      row = { "block" => source.block, "file" => source.path, "line" => line, "model" => source.model_name,
              "table" => source.model.table_name }
      decide(source, row, header, cells, seen, warnings)
    end
  end

  def decide(source, row, header, cells, seen, warnings)
    if cells.size != header.size
      return refuse(row.merge("key" => cells.first.to_s.strip), "Has #{cells.size} cells, the header has #{header.size}")
    end

    attrs, notes, problem = convert(source, header.zip(cells))
    key = source.key.map { attrs[_1.to_s].to_s }.join(", ")
    row["key"] = key
    row["notes"] = notes if notes.any?
    return refuse(row, problem) if problem
    return refuse(row, "Duplicate of line #{seen[key.downcase]}") if seen.key?(key.downcase)

    seen[key.downcase] = row["line"]
    existing = find_existing(source, attrs)
    existing ? skip(row, existing, attrs) : create(source, row, attrs, warnings)
  end

  def convert(source, pairs)
    attrs = {}
    notes = []
    problem = nil
    pairs.each do |column, raw|
      attr = source.columns.fetch(column)
      value = raw&.strip.presence
      notes << "spaces trimmed in #{attr}" if raw.present? && raw != raw.strip
      value, error = typed(attr, column, value)
      problem ||= error
      attrs[attr.to_s] = value
    end
    [ source.columns.values.to_h { [ _1.to_s, attrs[_1.to_s] ] }, notes, problem ]
  end

  def typed(attr, column, value)
    return [ nil, nil ] if value.nil?

    if INTEGERS.include?(attr)
      value.match?(/\A\d+\z/) ? [ value.to_i, nil ] : [ value, %(#{column} is "#{value}": must be a whole number) ]
    elsif YES_NO.include?(attr)
      flag = { "yes" => true, "no" => false }[value.downcase]
      flag.nil? ? [ value, %(#{column} is "#{value}": must be Yes or No) ] : [ flag, nil ]
    else
      [ value, nil ]
    end
  end

  def find_existing(source, attrs)
    values = source.key.map { attrs[_1.to_s] }
    return nil if values.any?(&:blank?)

    table = source.model.table_name
    clause = source.key.map { "LOWER(#{table}.#{_1}) = ?" }.join(" AND ")
    source.model.where(clause, *values.map(&:downcase)).order(:id).first
  end

  def skip(row, existing, attrs)
    drift = attrs.filter_map do |attr, value|
      current = attr == "logo" ? (existing.logo.filename.to_s if existing.logo.attached?) : existing.public_send(attr)
      [ attr, [ current, value ] ] unless blank_to_nil(current) == blank_to_nil(value)
    end.to_h
    row.merge("decision" => "skip_exists", "existing_id" => existing.id).tap { _1["drift"] = drift if drift.any? }
  end

  def blank_to_nil(value) = value == false ? false : value.presence

  def create(source, row, attrs, warnings)
    record = source.model.new(attrs.except("logo"))
    attach_logo(record, row, attrs["logo"], warnings) if attrs["logo"]
    return refuse(row, record.errors.full_messages.join("; ")) unless record.save

    row["id"] = record.id unless @dry_run
    row.merge("decision" => "create", "attrs" => attrs)
  end

  def attach_logo(record, row, filename, warnings)
    file = @dir.join(row["block"], "logos", filename)
    if file.file?
      record.logo.attach(io: StringIO.new(file.binread), filename: filename)
      row["attached"] = true
    else
      note = "logo file not found: logos/#{filename}"
      (row["notes"] ||= []) << note
      warnings << "#{row['file']} line #{row['line']}: #{note}"
    end
  end

  def refuse(row, reason)
    row.delete("attached")
    row.merge("decision" => "refuse", "reason" => reason)
  end
end
