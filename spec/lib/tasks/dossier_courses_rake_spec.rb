# spec/lib/tasks/dossier_courses_rake_spec.rb
require "rails_helper"
require "rake"

# `dossier:courses:apply` reads the course providers' descriptions from a private, git-ignored file
# (docs/private/seeds/course_providers.yml, or PROVIDERS=<path>): career data stays out of the repo.
RSpec.describe "rake dossier:courses:apply" do
  let!(:charlie) { create(:user, :content_creator) }
  let!(:dir) { Pathname(Dir.mktmpdir) }
  let(:default_path) { Rails.root.join("docs/private/seeds/course_providers.yml").to_s }

  before(:all) { Rails.application.load_tasks unless Rake::Task.task_defined?("dossier:courses:apply") }
  after { FileUtils.rm_rf(dir) }

  let(:task_env_keys) { %w[PROVIDERS DRY_RUN] }

  # Every key the task reads is stubbed (nil unless given), so a developer's shell can't change the result.
  def with_env(env)
    allow(ENV).to receive(:[]).and_call_original
    task_env_keys.each { |key| allow(ENV).to receive(:[]).with(key).and_return(env[key]) }
  end

  def run_task(*args, env: {})
    with_env(env)
    task = Rake::Task["dossier:courses:apply"]
    task.reenable
    task.invoke(*args)
  end

  let(:rows) { [ { "name" => "Made-Up Academy", "description" => "An invented training school used only by this spec's examples." } ] }
  let(:providers_file) { dir.join("providers.yml").tap { |path| path.write(rows.to_yaml) } }

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Applies the providers' descriptions from the file PROVIDERS names" do
      expect { run_task("", charlie.email_address, env: { "PROVIDERS" => providers_file.to_s }) }
        .to output(/Added provider Made-Up Academy/).to_stdout

      expect(Dossier::Organisation.find_by!(name: "Made-Up Academy").description)
        .to eq("An invented training school used only by this spec's examples.")
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Stops with a message naming the file when PROVIDERS points at nothing, saving nothing" do
      missing = dir.join("nope.yml").to_s

      expect { run_task("", charlie.email_address, env: { "PROVIDERS" => missing }) }
        .to raise_error(SystemExit).and output(/No course providers file at #{Regexp.escape(missing)}/).to_stderr
      expect(Dossier::Organisation.count).to eq(0)
    end

    it "Stops when the providers file is empty, rather than reporting nothing to change" do
      empty = dir.join("empty.yml").tap { |path| path.write("# nothing yet\n") }

      expect { run_task("", charlie.email_address, env: { "PROVIDERS" => empty.to_s }) }
        .to raise_error(SystemExit).and output(/#{Regexp.escape(empty.to_s)} holds no course providers/).to_stderr
      expect(Dossier::Organisation.count).to eq(0)
    end

    it "Stops with the file's problem when an entry has no name, saving nothing" do
      broken = dir.join("broken.yml").tap { |path| path.write([ { "description" => "No name here." } ].to_yaml) }

      expect { run_task("", charlie.email_address, env: { "PROVIDERS" => broken.to_s }) }
        .to raise_error(SystemExit).and output(/Nothing applied\. .*entry 1 has no name/).to_stderr
      expect(Dossier::Organisation.count).to eq(0)
    end
  end

  # 3) Alternative Paths ──────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Reads the private default file when PROVIDERS isn't set" do
      allow(File).to receive(:file?).and_call_original
      allow(File).to receive(:file?).with(default_path).and_return(true)
      allow(YAML).to receive(:safe_load_file).and_call_original
      allow(YAML).to receive(:safe_load_file).with(default_path).and_return(rows)

      expect { run_task("", charlie.email_address) }.to output(/Added provider Made-Up Academy/).to_stdout
      expect(Dossier::Organisation.find_by(name: "Made-Up Academy")).to be_present
    end

    it "Says where the private default file should be when it's missing, saving nothing" do
      allow(File).to receive(:file?).and_call_original
      allow(File).to receive(:file?).with(default_path).and_return(false)

      expect { run_task("", charlie.email_address) }
        .to raise_error(SystemExit).and output(/No course providers file at #{Regexp.escape(default_path)}/).to_stderr
      expect(Dossier::Organisation.count).to eq(0)
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Reports the change but saves nothing on a dry run" do
      expect { run_task("", charlie.email_address, env: { "PROVIDERS" => providers_file.to_s, "DRY_RUN" => "1" }) }
        .to output(/Added provider Made-Up Academy.*dry run/m).to_stdout

      expect(Dossier::Organisation.find_by(name: "Made-Up Academy")).to be_nil
    end
  end
end
