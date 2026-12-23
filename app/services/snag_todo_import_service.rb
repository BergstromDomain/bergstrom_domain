# app/services/snag_todo_import_service.rb
#
# Turns the open `- [ ]` items in the docs/context-prompts/active/*_ToDo*.md files into snags (Snag Block 6).
# The files are only read: they stay the master copy until Snag is in production (Q-B6, Option B).
#
# One item is a top-level `- [ ]` line plus the indented lines under it (continuations and nested bullets);
# a blank line, a heading or the next top-level bullet ends it. Each item gets:
# * App from the file name (Chronicle → blog_posts, …; BergstromDomain and Claude → core; any other file is
#   refused rather than guessed);
# * Type Bug in a "Review findings not fixed" section, Other elsewhere;
# * Priority from its leading tag (CRITICAL/BLOCKING, HIGH or [8]–[10], MEDIUM or [5]–[7], LOW/LISTED or
#   [1]–[4]; none → Medium);
# * Summary: its first sentence without the tag or Markdown marks, cut to 120 characters with "…";
# * Description: the item as written, then "Imported from <file>, <section>".
#
# Each item also has a key (Snag #109): the SHA-256 of its full text, spacing ignored, without the file or
# app. An item is "already imported" when a snag has its key, so an edited Summary, a moved item or a new
# item sharing a first sentence is never mistaken. A snag imported before keys existed has none: an item
# with no keyed snag matches one of those by Summary (its own app first, then any app), once, and its key
# is stored (decision "update"; Nik's Option A, 2026-12-24). That match is refused, with the reason, when it
# would be a guess: two items in the run share the Summary, or two such snags do. An edited item has a new
# key, so it is created again (Nik's choice: the full text); its row notes a snag with the same Summary.
#
# `plan` decides every item (create, update a key, skip as already imported, refuse with the reason) and saves nothing;
# `apply!` saves the planned snags in one transaction, and saves none if any item is refused. Rows follow
# the data-import skill's plan.json / log.json shape (file, line, decision, …).
class SnagTodoImportService
  class Error < StandardError; end

  DEFAULT_FILES = "docs/context-prompts/active/*_ToDo*.md".freeze

  APP_FOR_FILE = {
    "Chronicle" => "blog_posts", "Occasions" => "event_tracker", "Cookbook" => "recipes", "Dossier" => "dossier",
    "Docket" => "docket", "Snag" => "snag", "BergstromDomain" => Snag::CORE_APP, "Claude" => Snag::CORE_APP
  }.freeze

  # Looks like a checkbox in any Markdown list form; anything that isn't a plain top-level "- [ ]" item (or
  # nested inside one) is refused, so an item the parser can't read is never dropped without a word.
  LOOSE_CHECKBOX = /\A\s*(?:[-*+]|\d+\.)\s*\[[^\]]?\]/

  TAG = /\[(\d+)[^\]]*\]|\b(CRITICAL|BLOCKING|HIGH|MEDIUM|LOW|LISTED)\b/
  # A full stop that ends a sentence: not the one inside "e.g.", "i.e." or "etc.".
  SENTENCE = /\A.*?(?<!\be\.g|\bi\.e|\betc)\.(?=\s|\z)/
  LEADING_TAGS = /\A(?:(?:\[\d+[^\]]*\]|CRITICAL|BLOCKING|HIGH|MEDIUM|LOW|LISTED)\s*\/?\s*)+/

  def initialize(paths: Dir.glob(Rails.root.join(DEFAULT_FILES)).sort, reporter_email: nil)
    @paths = paths.map { |path| Pathname(path) }
    @reporter_email = reporter_email
  end

  def plan
    reporter = SnagReportService.reporter(@reporter_email)
    all_items = @paths.flat_map { |path| items(path) }
    # How many different items (keys) that could still claim a snag imported before keys existed share each
    # Summary in this run: more than one makes a Summary match a guess. Items whose key is already stored (they
    # are skipped) and items that will be refused don't count.
    stored_keys = Snag.where(todo_key: all_items.map { |item| key_for(item) }).pluck(:todo_key).to_set
    @items_per_summary = all_items.reject { |item| item[:unreadable] || app_for(item[:file]).nil? || stored_keys.include?(key_for(item)) }
                                  .group_by { |item| summary_for(item[:lines]) }
                                  .transform_values { |group| group.map { |item| key_for(item) }.uniq.size }
    seen = {}
    claimed = []
    all_items.map do |item|
      row = decide(item, reporter, claimed, seen)
      claimed << row[:snag_id] if row[:decision] == "update"
      seen[row[:todo_key]] ||= "#{row[:file]} line #{row[:line]}" unless item[:unreadable]
      row
    end
  end

  def apply!
    rows = plan
    refused = rows.select { |row| row[:decision] == "refuse" }
    raise Error, refused.map { |row| "#{row[:file]} line #{row[:line]}: #{row[:reason]}" }.join("; ") if refused.any?

    Snag.transaction do
      rows.map do |row|
        case row[:decision]
        when "create"
          snag = SnagReportService.call(summary: row[:summary], description: row[:description], app: row[:app],
                                        kind: row[:kind], priority: row[:priority], reporter_email: @reporter_email,
                                        source: :todo_file, todo_key: row[:todo_key])
          row.merge(snag_id: snag.id)
        when "update"
          Snag.find(row[:snag_id]).update!(todo_key: row[:todo_key])
          row
        else
          row
        end
      end
    end
  end

  private

  def items(path)
    section = nil
    current = nil
    found = []

    path.each_line.with_index(1) do |line, number|
      line = line.chomp
      if (heading = line[/\A#+\s+(.*)/, 1])
        current = nil
        section = heading.strip
      elsif (open = line.match(/\A- \[( |x|X)\] (.*)/))
        current = open[1] == " " ? { file: path.basename.to_s, line: number, section: section, lines: [ open[2] ] } : nil
        found << current if current
      elsif current && line.match?(/\A\s+\S/)
        current[:lines] << line.strip
      elsif line.match?(LOOSE_CHECKBOX) && !line.match?(/\A\s*[-*+]\s*\[[xX]\]/)
        current = nil
        found << { file: path.basename.to_s, line: number, section: section, lines: [ line.strip ], unreadable: true }
      else
        current = nil
      end
    end
    found
  end

  def decide(item, reporter, claimed, seen)
    first = item[:lines].first
    row = {
      file: item[:file], line: item[:line], section: item[:section],
      app: app_for(item[:file]), kind: item[:section].to_s.start_with?("Review findings not fixed") ? "bug" : "other",
      priority: priority_for(first), summary: summary_for(item[:lines]),
      description: description_for(item), todo_key: key_for(item)
    }

    if item[:unreadable]
      row.merge(decision: "refuse", reason: "a checkbox the import can't read; write it as \"- [ ] …\" at the start of the line")
    elsif row[:app].nil?
      row.merge(decision: "refuse", reason: "no app for the file #{item[:file]}")
    elsif (existing = Snag.find_by(todo_key: row[:todo_key]))
      row.merge(decision: "skip", reason: "already imported as Snag ##{existing.id}", snag_id: existing.id)
    elsif seen[row[:todo_key]]
      # The same item twice in one run (a repeated finding) makes one snag, and claims nothing.
      row.merge(decision: "skip", reason: "same as #{seen[row[:todo_key]]}")
    elsif (legacy = legacy_candidates(row, claimed)).any?
      legacy_decision(row, legacy)
    elsif (errors = errors_for(row, reporter)).any?
      row.merge(decision: "refuse", reason: errors.to_sentence)
    elsif (keyed = Snag.where.not(todo_key: nil).where(summary: row[:summary]).order(:id).first)
      row.merge(decision: "create", reason: "Snag ##{keyed.id} has the same Summary; check this isn't the same item edited")
    else
      row.merge(decision: "create")
    end
  end

  # Snags imported before keys existed with this Summary: those in the item's own app if any, else any app.
  def legacy_candidates(row, claimed)
    candidates = Snag.source_todo_file.where(todo_key: nil, summary: row[:summary]).where.not(id: claimed).order(:id).to_a
    own_app = candidates.select { |snag| snag.app == row[:app] }
    own_app.any? ? own_app : candidates
  end

  def legacy_decision(row, legacy)
    numbers = legacy.map { |snag| "##{snag.id}" }
    if legacy.size > 1
      return row.merge(decision: "refuse", reason: "Snags #{numbers.to_sentence} share this Summary and have no key yet; give the key by hand")
    end

    snag = legacy.first
    sharing = @items_per_summary.fetch(row[:summary], 1)
    if sharing > 1
      return row.merge(decision: "refuse", reason: "#{sharing} items share this Summary and Snag ##{snag.id} has no key yet; give the key by hand")
    end

    snag.todo_key = row[:todo_key]
    return row.merge(decision: "refuse", reason: "Snag ##{snag.id} can't take its key: #{snag.errors.full_messages.to_sentence}") unless snag.valid?

    row.merge(decision: "update", reason: "matches Snag ##{snag.id} by Summary", snag_id: snag.id)
  end

  def errors_for(row, reporter)
    snag = reporter.snags.new(summary: row[:summary], app: row[:app], kind: row[:kind], priority: row[:priority],
                              source: :todo_file, description: SnagReportService.description_html(row[:description]))
    snag.valid? ? [] : snag.errors.full_messages
  end

  def key_for(item)
    Digest::SHA256.hexdigest(item[:lines].join(" ").squish)
  end

  def app_for(file)
    APP_FOR_FILE[file[/\A([A-Za-z]+)_ToDo/, 1]]
  end

  def priority_for(text)
    tag = text.match(/\A\s*(?:#{TAG})/)
    return "medium" unless tag

    if tag[1]
      case tag[1].to_i
      when 8.. then "high"
      when 5..7 then "medium"
      else "low"
      end
    else
      { "CRITICAL" => "critical", "BLOCKING" => "critical", "HIGH" => "high", "MEDIUM" => "medium" }.fetch(tag[2], "low")
    end
  end

  def summary_for(lines)
    text = lines.first(3).join(" ").sub(LEADING_TAGS, "").gsub(/\*\*|`/, "").squish
    sentence = text[SENTENCE] || text
    sentence.length > Snag::SUMMARY_MAX_LENGTH ? "#{sentence[0, Snag::SUMMARY_MAX_LENGTH - 1].rstrip}…" : sentence
  end

  def description_for(item)
    "#{item[:lines].join("\n")}\n\nImported from #{item[:file]}#{", #{item[:section]}" if item[:section]}"
  end
end
