# spec/services/snag_todo_import_service_spec.rb
require "rails_helper"

# Snag Block 6: the open `- [ ]` items in the *_ToDo*.md files become snags (Snag_App.md, TEST DESIGN Block 6).
# `plan` decides each item without saving; `apply` saves the planned snags in one transaction. The files are
# only read (Q-B6, Option B). These examples write their own files, never the real ones.
RSpec.describe SnagTodoImportService do
  let!(:sam) { create(:user, :system_admin) }
  let(:dir) { Pathname(Dir.mktmpdir) }

  after { FileUtils.rm_rf(dir) }

  def write(name, content)
    dir.join(name).tap { |path| path.write(content) }
  end

  def service(*paths) = described_class.new(paths: paths)
  # A ToDo item's key (Snag #109): the SHA-256 of its full text, spacing ignored, without the file or app.
  def key_of(text) = Digest::SHA256.hexdigest(text.squish)

  let(:chronicle) do
    write("Chronicle_ToDos.md", <<~MD)
      # Chronicle ToDos

      ## Open
      - [ ] The Chronicle landing page needs a better About card.

      ## Review findings not fixed: feature/x (2026-12-01)
      - [ ] [6] `app/models/blog_post.rb:12` (as of abc1234): a draft can be liked. Fix: refuse it. (pr-test-analyzer)
      - [ ] HIGH `app/controllers/blog_posts_controller.rb:40` (as of abc1234): a failed save shows no error. Fix: render. (silent-failure-hunter)
      - [ ] LISTED Pat can comment. Fix: check status. (persona-permission-auditor)
    MD
  end

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Stores each created snag's key, the fingerprint of the item's full text" do
      file = write("Snag_ToDos.md", "- [ ] A first sentence.\n  And a second line.\n")
      service(file).apply!
      expect(Snag.last.todo_key).to eq(key_of("A first sentence. And a second line."))
    end

    it "Plans one snag per open item with its App, Type, Priority, Summary and Description" do
      rows = service(chronicle).plan

      expect(rows.map { |row| row.slice(:decision, :app, :kind, :priority) }).to eq([
        { decision: "create", app: "blog_posts", kind: "other", priority: "medium" },
        { decision: "create", app: "blog_posts", kind: "bug",   priority: "medium" },
        { decision: "create", app: "blog_posts", kind: "bug",   priority: "high" },
        { decision: "create", app: "blog_posts", kind: "bug",   priority: "low" }
      ])
      expect(rows.second[:summary]).to eq("app/models/blog_post.rb:12 (as of abc1234): a draft can be liked.")
      expect(rows.second[:description]).to include("Fix: refuse it.")
      expect(rows.second[:description]).to end_with("Imported from Chronicle_ToDos.md, Review findings not fixed: feature/x (2026-12-01)")
      expect(rows.map { |row| row[:line] }).to eq([ 4, 7, 8, 9 ])
    end

    it "Applies the plan as ToDo-file snags from the first System Admin, and logs their numbers" do
      log = service(chronicle).apply!

      snags = Snag.order(:id).to_a
      expect(snags.size).to eq(4)
      expect(snags.map(&:source).uniq).to eq([ "todo_file" ])
      expect(snags.map { |snag| [ snag.app, snag.kind, snag.priority ] }).to eq([
        %w[blog_posts other medium], %w[blog_posts bug medium], %w[blog_posts bug high], %w[blog_posts bug low]
      ])
      expect(snags.map(&:user).uniq).to eq([ sam ])
      expect(log.map { |row| row[:snag_id] }).to eq(snags.map(&:id))
      expect(snags.second.description.to_plain_text).to include("Fix: refuse it.", "Imported from Chronicle_ToDos.md")
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Stores no keys when it refuses to apply because of another item" do
      legacy = create(:snag, user: sam, source: :todo_file, app: "snag", summary: "The Save button is broken.")
      file = write("Snag_ToDos.md", "- [ ] The Save button is broken.\n* [ ] A checkbox it can't read.\n")

      expect { service(file).apply! }.to raise_error(SnagTodoImportService::Error)
      expect(legacy.reload.todo_key).to be_nil
    end

    it "Refuses, with the reason, to store a key on an old snag that is no longer valid" do
      legacy = create(:snag, user: sam, source: :todo_file, app: "snag", summary: "The Save button is broken.")
      legacy.update_column(:fixed_in, "x" * (Snag::FIXED_IN_MAX_LENGTH + 1))
      file = write("Snag_ToDos.md", "- [ ] The Save button is broken.\n")

      row = service(file).plan.first
      expect(row[:decision]).to eq("refuse")
      expect(row[:reason]).to start_with("Snag ##{legacy.id} can't take its key:")
    end

    it "Imports a new item whose first sentence matches an older one, because its text differs (Snag #109)" do
      old = write("Snag_ToDos.md", "- [ ] The Save button is broken. On recipes.\n")
      service(old).apply!
      new = write("Snag_ToDos.md", "- [ ] The Save button is broken. On recipes.\n- [ ] The Save button is broken. On people.\n")

      expect(service(new).plan.map { |row| row[:decision] }).to eq(%w[skip create])
    end

    it "Doesn't import an item again after its snag's Summary was edited in Snag (Snag #109)" do
      file = write("Snag_ToDos.md", "- [ ] The Save button is broken.\n")
      service(file).apply!
      Snag.last.update!(summary: "Save is broken on the recipe form")

      expect(service(file).plan.map { |row| row[:decision] }).to eq(%w[skip])
    end

    it "Leaves out ticked items" do
      file = write("Docket_ToDos.md", "- [x] Done already.\n- [ ] Still open.\n")

      expect(service(file).plan.map { |row| row[:summary] }).to eq([ "Still open." ])
    end

    it "Skips items already imported, so a second run adds nothing" do
      service(chronicle).apply!

      rows = service(chronicle).plan
      expect(rows.map { |row| row[:decision] }.uniq).to eq([ "skip" ])
      expect(rows.first[:reason]).to eq("already imported as Snag ##{Snag.order(:id).first.id}")
      expect { service(chronicle).apply! }.not_to change(Snag, :count)
    end

    it "Refuses a checkbox line it can't read instead of dropping it" do
      file = write("Snag_ToDos.md", <<~MD)
        - [ ] Readable.
        * [ ] Star bullet.
        1. [ ] Numbered.
        - Plain bullet
          - [ ] Under a plain bullet.
        - [x] Done.
          - [ ] Under a done item.
      MD

      rows = service(file).plan
      expect(rows.map { |row| [ row[:line], row[:decision] ] })
        .to eq([ [ 1, "create" ], [ 2, "refuse" ], [ 3, "refuse" ], [ 5, "refuse" ], [ 7, "refuse" ] ])
      expect(rows.second[:reason]).to include("can't read")
    end

    it "Refuses a file it has no app for, rather than guessing Core" do
      file = write("Gallery_ToDos.md", "- [ ] Albums.\n")

      expect(service(file).plan.first).to include(decision: "refuse", reason: "no app for the file Gallery_ToDos.md")
    end

    it "Names every item that can't become a snag when it refuses to apply" do
      file = write("Snag_ToDos.md", "- [ ] **``**\n* [ ] Star bullet.\n")

      expect { service(file).apply! }.to raise_error(SnagTodoImportService::Error, /line 1: .*; Snag_ToDos\.md line 2: /)
      expect(Snag.count).to eq(0)
    end

    it "Refuses to plan when there is no reporter" do
      sam.destroy!

      expect { service(chronicle).plan }.to raise_error(SnagReportService::Error, /No reporter/)
    end

    it "Saves nothing when one item can't become a snag, and names the file and line" do
      file = write("Snag_ToDos.md", "- [ ] A fine item.\n- [ ] **``**\n")

      expect(service(file).plan.last).to include(decision: "refuse", line: 2)
      expect { service(file).apply! }
        .to raise_error(SnagTodoImportService::Error, /Snag_ToDos\.md line 2: Summary can't be blank/)
      expect(Snag.count).to eq(0)
    end
  end

  # 3) Alternative Paths ──────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Still recognises an item whose lines were re-wrapped or spaced differently" do
      service(write("Snag_ToDos.md", "- [ ] The Save button is broken on recipes.\n")).apply!
      rewrapped = write("Snag_ToDos.md", "- [ ] The Save button is   broken\n  on recipes.\n")
      expect(service(rewrapped).plan.first[:decision]).to eq("skip")
    end

    it "Treats an item whose words changed after a keyed import as a new item, noting the snag it may repeat" do
      service(write("Snag_ToDos.md", "- [ ] The Save button is broken.\n")).apply!
      reworded = write("Snag_ToDos.md", "- [ ] HIGH The Save button is broken.\n")

      row = service(reworded).plan.first
      expect(row[:decision]).to eq("create")
      expect(row[:reason]).to eq("Snag ##{Snag.last.id} has the same Summary; check this isn't the same item edited")
    end

    it "Recognises an item moved to another app's ToDo file by its key (Snag #109)" do
      service(write("BergstromDomain_ToDo.md", "- [ ] Occasions needs address fields.\n")).apply!
      moved = write("Occasions_ToDos.md", "- [ ] Occasions needs address fields.\n")

      row = service(moved).plan.first
      expect(row[:decision]).to eq("skip")
      expect(row[:reason]).to eq("already imported as Snag ##{Snag.last.id}")
    end

    it "Stores the key on a snag imported before keys existed, matched once by its Summary in any app" do
      legacy = create(:snag, user: sam, source: :todo_file, app: "event_tracker", summary: "Occasions needs address fields.")
      file = write("BergstromDomain_ToDo.md", "- [ ] Occasions needs address fields.\n")

      row = service(file).plan.first
      expect(row[:decision]).to eq("update")
      expect(row[:reason]).to eq("matches Snag ##{legacy.id} by Summary")
      expect { service(file).apply! }.not_to change(Snag, :count)
      expect(legacy.reload.todo_key).to eq(key_of("Occasions needs address fields."))
      expect(service(file).plan.first[:decision]).to eq("skip")
    end

    it "Cuts a long first sentence to 120 characters with an ellipsis" do
      file = write("Occasions_ToDos.md", "- [ ] #{'word ' * 60}\n")

      summary = service(file).plan.first[:summary]
      expect(summary.length).to eq(120)
      expect(summary).to end_with("…")
    end

    it "Files BergstromDomain and Claude items under Core" do
      site = write("BergstromDomain_ToDo.md", "- [ ] A site-wide thing.\n")
      claude = write("Claude_ToDos.md", "- [ ] A skill thing.\n")

      expect(service(site, claude).plan.map { |row| row[:app] }).to eq(%w[core core])
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Prefers an old snag in the item's own app over one with the same Summary in another app" do
      create(:snag, user: sam, source: :todo_file, app: "blog_posts", summary: "Add address fields.")
      own_app = create(:snag, user: sam, source: :todo_file, app: "event_tracker", summary: "Add address fields.")
      file = write("Occasions_ToDos.md", "- [ ] Add address fields.\n")

      expect(service(file).plan.first[:snag_id]).to eq(own_app.id)
    end

    it "Refuses to guess when two items share the Summary of a snag imported before keys existed" do
      legacy = create(:snag, user: sam, source: :todo_file, app: "snag", summary: "The Save button is broken.")
      file = write("Snag_ToDos.md", "- [ ] The Save button is broken. On recipes.\n- [ ] The Save button is broken. On people.\n")

      rows = service(file).plan
      expect(rows.map { |row| row[:decision] }).to eq(%w[refuse refuse])
      expect(rows.first[:reason]).to eq("2 items share this Summary and Snag ##{legacy.id} has no key yet; give the key by hand")
    end

    it "Refuses to guess when two snags imported before keys existed share the item's Summary in its app" do
      first = create(:snag, user: sam, source: :todo_file, app: "snag", summary: "The Save button is broken.")
      second = create(:snag, user: sam, source: :todo_file, app: "snag", summary: "The Save button is broken.")
      file = write("Snag_ToDos.md", "- [ ] The Save button is broken.\n")

      row = service(file).plan.first
      expect(row[:decision]).to eq("refuse")
      expect(row[:reason]).to eq("Snags ##{first.id} and ##{second.id} share this Summary and have no key yet; give the key by hand")
    end

    it "Doesn't count an item whose key is already stored when deciding a Summary match is a guess" do
      service(write("Snag_ToDos.md", "- [ ] The Save button is broken. On recipes.\n")).apply!
      legacy = create(:snag, user: sam, source: :todo_file, app: "snag", summary: "The Save button is broken.")
      file = write("Snag_ToDos.md", "- [ ] The Save button is broken. On recipes.\n- [ ] The Save button is broken. On people.\n")

      rows = service(file).plan
      expect(rows.map { |row| row[:decision] }).to eq(%w[skip update])
      expect(rows.last[:snag_id]).to eq(legacy.id)
    end

    it "Doesn't let a repeated item use up a snag imported before keys existed" do
      legacy = create(:snag, user: sam, source: :todo_file, app: "snag", summary: "Same finding.")
      file = write("Snag_ToDos.md", "- [ ] Same finding.\n- [ ] Same finding.\n")

      rows = service(file).plan
      expect(rows.map { |row| row[:decision] }).to eq(%w[update skip])
      expect(rows.first[:snag_id]).to eq(legacy.id)
      expect(rows.last[:snag_id]).to be_nil
    end

    it "Never matches a snag reported in the app or by Claude Code, even with the same Summary" do
      create(:snag, user: sam, source: :claude_code, app: "snag", summary: "The Save button is broken.")
      create(:snag, user: sam, source: :user, app: "snag", summary: "The Save button is broken.")
      file = write("Snag_ToDos.md", "- [ ] The Save button is broken.\n")
      expect(service(file).plan.first[:decision]).to eq("create")
    end

    it "Maps every severity tag to its Priority" do
      file = write("Snag_ToDos.md", <<~MD)
        - [ ] CRITICAL One.
        - [ ] BLOCKING Two.
        - [ ] [9] Three.
        - [ ] [6 structure] Four.
        - [ ] [2] Five.
        - [ ] LOW Six.
        - [ ] [5] / MEDIUM Seven.
        - [ ] [10] Eight.
        - [ ] [8] Nine.
        - [ ] [7] Ten.
        - [ ] [4] Eleven.
      MD

      expect(service(file).plan.map { |row| row[:priority] })
        .to eq(%w[critical critical high medium low low medium high high medium low])
      expect(service(file).plan.map { |row| row[:summary] }[6]).to eq("Seven.")
    end

    it "Strips Markdown marks and the severity tag from the Summary" do
      file = write("Snag_ToDos.md", "- [ ] MEDIUM `app/x.rb:8` (as of abc): **Something** breaks. Fix: mend it.\n")

      expect(service(file).plan.first[:summary]).to eq("app/x.rb:8 (as of abc): Something breaks.")
    end

    it "Doesn't end the Summary's sentence at e.g., i.e. or etc." do
      file = write("Snag_ToDos.md", "- [ ] Add fields (e.g. street, i.e. where, etc. and so on). Later text.\n")

      expect(service(file).plan.first[:summary]).to eq("Add fields (e.g. street, i.e. where, etc. and so on).")
    end

    it "Makes one snag of the same item written twice in one run" do
      file = write("Snag_ToDos.md", "- [ ] The same finding.\n- [ ] The same finding.\n")

      rows = service(file).plan
      expect(rows.map { |row| row[:decision] }).to eq(%w[create skip])
      expect(rows.last[:reason]).to eq("same as Snag_ToDos.md line 1")
    end

    it "Ends an item at a blank line" do
      file = write("Docket_ToDos.md", "- [ ] One.\n\n  indented after a blank line\n")

      rows = service(file).plan
      expect(rows.size).to eq(1)
      expect(rows.first[:description]).not_to include("indented after a blank line")
    end

    it "Plans nothing for a file with no open items" do
      file = write("Docket_ToDos.md", "# Docket ToDos\n\n## Open\n")

      expect(service(file).plan).to be_empty
    end

    it "Keeps continuation lines and nested bullets with their item" do
      file = write("Docket_ToDos.md", <<~MD)
        - [ ] Sharing a list should
          tell the other owner.
          - by email, later
        - [ ] Another item.
      MD

      rows = service(file).plan
      expect(rows.size).to eq(2)
      expect(rows.first[:summary]).to eq("Sharing a list should tell the other owner.")
      expect(rows.first[:description]).to include("- by email, later")
    end
  end
end
