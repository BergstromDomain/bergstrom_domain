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
