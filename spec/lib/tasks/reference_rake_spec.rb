# spec/lib/tasks/reference_rake_spec.rb

require "rails_helper"
require "rake"

RSpec.describe "rake reference:load" do
  let(:dir) { Pathname(Dir.mktmpdir) }
  let(:out) { dir.join("work/log.json") }
  let(:adam) { create(:user, :admin, first_name: "Adam", last_name: "Admin") }

  before(:all) { Rails.application.load_tasks unless Rake::Task.task_defined?("reference:load") }
  after { FileUtils.rm_rf(dir) }

  def write(path, content)
    dir.join(path).dirname.mkpath
    dir.join(path).write(content)
  end

  def run_task(app, env = {})
    env = { "DIR" => dir.to_s, "OUT" => out.to_s, "DRY_RUN" => nil }.merge(env)
    allow(ENV).to receive(:[]).and_call_original
    env.each { |key, value| allow(ENV).to receive(:[]).with(key).and_return(value) }
    task = Rake::Task["reference:load"]
    task.reenable
    task.invoke(app, adam.email_address)
  end

  before { write("chronicle/blog_categories.csv", "Name,Icon,Description\nTravel,plane,Posts about travel\n") }

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Loads the app and writes log.json to OUT" do
      expect { run_task("chronicle") }.to output(/chronicle: create 1.*Wrote/m).to_stdout

      expect(BlogCategory.pluck(:name)).to eq([ "Travel" ])
      expect(JSON.parse(out.read)["blocks"].keys).to eq([ "chronicle" ])
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Stops before loading anything when a JSON file beside OUT can't be read" do
      write("work/approvals.json", "{ not json")

      expect { run_task("chronicle") }
        .to raise_error(SystemExit).and output(/Stopped: .*approvals.json: can't be read/).to_stderr
      expect(BlogCategory.count).to eq(0)
      expect(out).not_to exist
    end

    it "Keeps the reason it stopped when OUT can't be written either, and says the log wasn't written (Snag #21)" do
      allow_any_instance_of(BlogCategory).to receive(:save).and_raise(RuntimeError, "disk full")
      allow(ReferenceDataLoader).to receive(:write).and_raise(Errno::EACCES, out.to_s)

      expect { run_task("chronicle") }
        .to raise_error(SystemExit)
        .and output(/Stopped: chronicle: nothing saved \(RuntimeError: disk full\).*log not written/m).to_stderr
      expect(BlogCategory.count).to eq(0)
    end

    it "Names the blocks saved but not logged when a later block stops and OUT can't be written (Snag #21)" do
      write("cookbook/cuisines.csv", "Name,Flag,Description\nGreek,x,y\n")
      write("cookbook/food_types.csv", "Name,Icon,Description\nSoups,soup,Warm bowls\n")
      write("cookbook/languages.csv", "Name,Code,Flag\nGreek,el,x\n")
      allow_any_instance_of(Cuisine).to receive(:save).and_raise(RuntimeError, "disk full")
      stub_const("ReferenceDataLoader::SOURCES", ReferenceDataLoader::SOURCES.select { %w[chronicle cookbook].include?(_1.block) })
      stub_const("ReferenceDataLoader::APPS", %w[chronicle cookbook])
      allow(ReferenceDataLoader).to receive(:write).and_raise(Errno::EACCES, out.to_s)

      expect { run_task("all") }
        .to raise_error(SystemExit)
        .and output(/Stopped: cookbook: nothing saved.*log not written: .*saved and not logged: chronicle/m).to_stderr
      expect(BlogCategory.count).to eq(1)
    end

    it "Says the log wasn't written and names the saved blocks when OUT fails after a successful run" do
      allow(ReferenceDataLoader).to receive(:write).and_raise(Errno::ENOSPC, out.to_s)

      expect { run_task("chronicle") }
        .to raise_error(SystemExit).and output(/Loaded, but \(log not written: .*saved and not logged: chronicle\)/).to_stderr
      expect(BlogCategory.count).to eq(1)
    end

    it "Names the saved blocks when a work file changes during the run and can't be read for the log" do
      allow(ReferenceDataLoader).to receive(:write).and_raise(JSON::ParserError, "unexpected token")

      expect { run_task("chronicle") }
        .to raise_error(SystemExit).and output(/Loaded, but \(log not written: unexpected token; saved and not logged: chronicle\)/).to_stderr
    end

    it "Stops a real run before loading anything when OUT under another name can't be read (Snag #19)" do
      write("work/log-2.json", "{ not json")

      expect { run_task("chronicle", "OUT" => dir.join("work/log-2.json").to_s) }
        .to raise_error(SystemExit).and output(/Stopped: log-2\.json: can't be read/).to_stderr
      expect(BlogCategory.count).to eq(0)
    end

    it "Warns when a saved block has no approval for this database in approvals.json (Snag #20)" do
      write("work/approvals.json", { "approvals" => [ { "block" => "chronicle", "databse" => ReferenceDataLoader.database, "quote" => "OK" } ] }.to_json)

      expect { run_task("chronicle") }
        .to output(/chronicle: no approval for #{ReferenceDataLoader.database} in approvals\.json.*Wrote/m).to_stdout
      expect(JSON.parse(out.read)["blocks"]["chronicle"]["approval"]).to be_nil
    end
  end

  # 3) Alternative Paths ──────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Logs a block's approval without a warning when approvals.json has it for this database (Snag #20)" do
      write("work/approvals.json", { "approvals" => [ { "block" => "chronicle", "database" => ReferenceDataLoader.database, "quote" => "OK" } ] }.to_json)

      expect { run_task("chronicle") }.not_to output(/no approval/).to_stdout
      expect(JSON.parse(out.read)["blocks"]["chronicle"]["approval"]).to eq("OK")
    end

    it "Plans a dry run over an unreadable plan.json, which it overwrites, with no approval warning (Snag #19, #20)" do
      plan = dir.join("work/plan.json")
      write("work/plan.json", "{ not json")

      expect { run_task("chronicle", "DRY_RUN" => "1", "OUT" => plan.to_s) }
        .to output(satisfy { _1.match?(/chronicle: create 1.*dry run: nothing saved/m) && !_1.include?("no approval") }).to_stdout
      expect(JSON.parse(plan.read)["rows"].size).to eq(1)
      expect(BlogCategory.count).to eq(0)
    end

    it "Writes the saved block to OUT and says so when a step after its commit fails" do
      allow_any_instance_of(ReferenceDataLoader).to receive(:load_file).and_wrap_original do |original, *args|
        ActiveRecord::Base.current_transaction.after_commit { raise "after commit" }
        original.call(*args)
      end

      expect { run_task("chronicle") }
        .to raise_error(SystemExit).and output(/chronicle: saved, but .*\(saved blocks are in OUT\)/).to_stderr
      expect(BlogCategory.count).to eq(1)
      expect(JSON.parse(out.read)["blocks"].keys).to eq([ "chronicle" ])
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Says blocks were planned, not saved, when a dry run stops" do
      write("cookbook/cuisines.csv", "Name,Flag,Description\nGreek,x,y\n")
      write("cookbook/food_types.csv", "Name,Icon,Description\nSoups,soup,Warm bowls\n")
      write("cookbook/languages.csv", "Name,Code,Flag\nGreek,el,x\n")
      allow_any_instance_of(Cuisine).to receive(:save).and_raise(RuntimeError, "disk full")
      sources = ReferenceDataLoader::SOURCES.select { %w[chronicle cookbook].include?(_1.block) }
      stub_const("ReferenceDataLoader::SOURCES", sources)
      stub_const("ReferenceDataLoader::APPS", %w[chronicle cookbook])

      expect { run_task("all", "DRY_RUN" => "1", "OUT" => dir.join("work/plan.json").to_s) }
        .to raise_error(SystemExit).and output(/Stopped: cookbook: nothing saved.*\(planned blocks are in OUT\)/).to_stderr
      expect(JSON.parse(dir.join("work/plan.json").read)["rows"].map { _1["block"] }.uniq).to eq([ "chronicle" ])
      expect(BlogCategory.count).to eq(0)
    end

    it "Doesn't claim blocks are in OUT when the first block saved nothing" do
      allow_any_instance_of(BlogCategory).to receive(:save).and_raise(RuntimeError, "disk full")

      expect { run_task("chronicle") }
        .to raise_error(SystemExit).and output(/Stopped: chronicle: nothing saved \(RuntimeError: disk full\)\n\z/).to_stderr
    end
  end
end
