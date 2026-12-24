# spec/lib/tasks/snag_rake_spec.rb
require "rails_helper"
require "rake"

# Snag Block 6: the terminal side of Snag. `snag:report` is how Claude Code reports a snag (Q-B4);
# `snag:import_todos` turns the open ToDo items into snags, planned first (DRY_RUN=1) and then applied.
RSpec.describe "rake snag" do
  let!(:sam) { create(:user, :system_admin) }
  let(:dir) { Pathname(Dir.mktmpdir) }

  before(:all) { Rails.application.load_tasks unless Rake::Task.task_defined?("snag:report") }
  after { FileUtils.rm_rf(dir) }

  let(:task_env_keys) { %w[DESCRIPTION_FILE REPORTER_EMAIL PRIORITY FILES DRY_RUN OUT] }

  # Every key the tasks read is stubbed (nil unless given), so a developer's shell can't change the result.
  def with_env(env)
    allow(ENV).to receive(:[]).and_call_original
    task_env_keys.each { |key| allow(ENV).to receive(:[]).with(key).and_return(env[key]) }
  end

  def run_task(name, *args, env: {})
    with_env(env)
    task = Rake::Task[name]
    task.reenable
    task.invoke(*args)
  end

  let(:description_file) { dir.join("description.txt").tap { |path| path.write("First paragraph.\n\nSecond paragraph.") } }

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Reports a snag from the terminal and prints where it is" do
      expect { run_task("snag:report", "The Save button does nothing", "recipes", env: { "DESCRIPTION_FILE" => description_file.to_s }) }
        .to output(%r{\ASnag #\d+ reported: /snag/snags/\d+\n\z}).to_stdout

      expect(Snag.last).to have_attributes(user: sam, source: "claude_code", app: "recipes", kind: "bug", priority: "medium")
    end

    it "Plans the ToDo import without saving, then applies it, writing plan.json and log.json" do
      todos = dir.join("Docket_ToDos.md").tap { |path| path.write("- [ ] One.\n- [ ] Two.\n") }
      plan = dir.join("work/plan.json")
      log = dir.join("work/log.json")

      expect { run_task("snag:import_todos", env: { "FILES" => todos.to_s, "DRY_RUN" => "1", "OUT" => plan.to_s }) }
        .to output(/create 2/).to_stdout
      expect(Snag.count).to eq(0)
      expect(JSON.parse(plan.read)["rows"].size).to eq(2)

      expect { run_task("snag:import_todos", env: { "FILES" => todos.to_s, "OUT" => log.to_s }) }
        .to output(/created 2/).to_stdout
      expect(Snag.source_todo_file.count).to eq(2)
      expect(JSON.parse(log.read)["rows"].map { |row| row["snag_id"] }).to eq(Snag.order(:id).ids)
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Says why and exits with a failure when the reporter email is unknown, saving nothing" do
      expect {
        run_task("snag:report", "Broken", "recipes",
                 env: { "DESCRIPTION_FILE" => description_file.to_s, "REPORTER_EMAIL" => "nobody@example.com" })
      }.to raise_error(SystemExit) { |exit| expect(exit.success?).to be(false) }
        .and output(/No user with the email nobody@example.com/).to_stderr
      expect(Snag.count).to eq(0)
    end

    it "Stops the import with the item named when one can't become a snag, saving nothing" do
      todos = dir.join("Snag_ToDos.md").tap { |path| path.write("- [ ] Fine.\n- [ ] **``**\n") }

      expect { run_task("snag:import_todos", env: { "FILES" => todos.to_s }) }
        .to raise_error(SystemExit) { |exit| expect(exit.success?).to be(false) }
        .and output(/Snag_ToDos\.md line 2/).to_stderr
      expect(Snag.count).to eq(0)
    end

    it "Says why and saves nothing when PRIORITY isn't one of Snag's priorities" do
      expect {
        run_task("snag:report", "Broken", "recipes", env: { "DESCRIPTION_FILE" => description_file.to_s, "PRIORITY" => "urgent" })
      }.to raise_error(SystemExit) { |exit| expect(exit.success?).to be(false) }
        .and output(/Not reported: Priority is not included in the list/).to_stderr
      expect(Snag.count).to eq(0)
    end

    it "Exits with a failure when the description file is missing" do
      expect { run_task("snag:report", "Broken", "recipes", env: { "DESCRIPTION_FILE" => dir.join("none.txt").to_s }) }
        .to raise_error(SystemExit) { |exit| expect(exit.success?).to be(false) }
        .and output(/DESCRIPTION_FILE/).to_stderr
      expect(Snag.count).to eq(0)
    end
  end

  # 3) Alternative Paths ──────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Takes the Type from the task and keeps the description's paragraphs" do
      expect {
        run_task("snag:report", "Add a print view", "core", "new_feature", env: { "DESCRIPTION_FILE" => description_file.to_s })
      }.to output(/reported/).to_stdout

      snag = Snag.last
      expect(snag.kind).to eq("new_feature")
      expect(snag.description.to_plain_text).to include("First paragraph.", "Second paragraph.")
    end

    it "Takes the Priority from PRIORITY, for a review finding rated high" do
      expect {
        run_task("snag:report", "Missing token check", "core", env: { "DESCRIPTION_FILE" => description_file.to_s, "PRIORITY" => "high" })
      }.to output(%r{\ASnag #\d+ reported: /snag/snags/\d+\n\z}).to_stdout
      expect(Snag.last.priority).to eq("high")
    end

    it "Reports the keys it stored on snags imported before keys existed (Snag #109)" do
      legacy = create(:snag, user: sam, source: :todo_file, app: "docket", summary: "One.")
      todos = dir.join("Docket_ToDos.md").tap { |path| path.write("- [ ] One.\n") }

      expect { run_task("snag:import_todos", env: { "FILES" => todos.to_s, "DRY_RUN" => "1" }) }
        .to output(/update 1.*key to store Docket_ToDos.md line 1: matches Snag ##{legacy.id} by Summary/m).to_stdout
      expect(legacy.reload.todo_key).to be_nil
      expect { run_task("snag:import_todos", env: { "FILES" => todos.to_s }) }
        .to output(/created 0, keys stored 1, skipped 0.*key stored Docket_ToDos.md line 1/m).to_stdout
      expect(legacy.reload.todo_key).to be_present
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Stops with its own message, not a stack trace, when the database refuses a key" do
      todos = dir.join("Docket_ToDos.md").tap { |path| path.write("- [ ] One.\n") }
      allow(SnagReportService).to receive(:call).and_raise(ActiveRecord::RecordNotUnique, "duplicate key")

      expect { run_task("snag:import_todos", env: { "FILES" => todos.to_s }) }
        .to raise_error(SystemExit).and output(/Stopped, nothing saved: duplicate key/).to_stderr
    end

    it "Prints the note on a new snag that may repeat an existing one" do
      create(:snag, user: sam, source: :todo_file, app: "docket", summary: "One.", todo_key: "an older key")
      todos = dir.join("Docket_ToDos.md").tap { |path| path.write("- [ ] One.\n") }

      expect { run_task("snag:import_todos", env: { "FILES" => todos.to_s, "DRY_RUN" => "1" }) }
        .to output(/note Docket_ToDos.md line 1: Snag #\d+ has the same Summary/).to_stdout
    end

    it "Uses Medium when PRIORITY is set but empty" do
      expect {
        run_task("snag:report", "Broken", "recipes", env: { "DESCRIPTION_FILE" => description_file.to_s, "PRIORITY" => "" })
      }.to output(%r{\ASnag #\d+ reported: /snag/snags/\d+\n\z}).to_stdout
      expect(Snag.last.priority).to eq("medium")
    end

    it "Takes PRIORITY in any case and with stray spaces, as typed by hand" do
      expect {
        run_task("snag:report", "Broken", "recipes", env: { "DESCRIPTION_FILE" => description_file.to_s, "PRIORITY" => " High " })
      }.to output(%r{\ASnag #\d+ reported: /snag/snags/\d+\n\z}).to_stdout
      expect(Snag.last.priority).to eq("high")
    end

    it "Says the snags were saved when OUT can't be written" do
      todos = dir.join("Docket_ToDos.md").tap { |path| path.write("- [ ] One.\n- [ ] Two.\n") }
      dir.join("file.txt").write("not a folder")

      expect { run_task("snag:import_todos", env: { "FILES" => todos.to_s, "OUT" => dir.join("file.txt/log.json").to_s }) }
        .to raise_error(SystemExit) { |exit| expect(exit.success?).to be(false) }
        .and output(/2 snags saved, but OUT could not be written/).to_stderr
      expect(Snag.source_todo_file.count).to eq(2)
    end

    it "Says there is nothing to import when no file has an open item" do
      todos = dir.join("Docket_ToDos.md").tap { |path| path.write("# Docket ToDos\n") }

      expect { run_task("snag:import_todos", env: { "FILES" => todos.to_s, "DRY_RUN" => "1" }) }
        .to output("nothing to import\n").to_stdout
    end
  end
end
