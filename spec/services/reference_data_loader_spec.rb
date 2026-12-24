# spec/services/reference_data_loader_spec.rb

require "rails_helper"

RSpec.describe ReferenceDataLoader do
  let(:dir) { Pathname(Dir.mktmpdir) }

  let(:adam)    { create(:user, :admin,           first_name: "Adam",    last_name: "Admin") }
  let(:sam)     { create(:user, :system_admin,    first_name: "Sam",     last_name: "SysAdmin") }
  let(:uno)     { create(:user,                   first_name: "Uno",     last_name: "User") }
  let(:charlie) { create(:user, :content_creator, first_name: "Charlie", last_name: "Content Creator") }
  let(:pat)     { create(:user, :pending,         first_name: "Pat",     last_name: "Pending") }
  let(:sue)     { create(:user, :suspended,       first_name: "Sue",     last_name: "Suspended") }

  after { FileUtils.rm_rf(dir) }

  # Synthetic sources, one set per app, in the committed files' layout.
  let(:sources) do
    {
    "chronicle/blog_categories.csv" => "Name,Icon,Description\nTravel,plane,Posts about travel\nFood,utensils,Posts about food\n",
    "cookbook/cuisines.csv" => "Name,Flag,Description\nGreek,🇬🇷,Recipes from Greece\nSwedish,🇸🇪,Recipes from Sweden\nThai,🇹🇭,Recipes from Thailand\n",
    "cookbook/food_types.csv" => "Name,Icon,Description\nSoups,soup,Warm bowls\nSalads,salad,Fresh greens\nDesserts,cake,Sweet things\n",
    "cookbook/languages.csv" => "Name,Code,Flag\nEnglish,en,🇬🇧\nSwedish,sv,🇸🇪\nGreek,el,🇬🇷\n",
    "dossier/credential_types.csv" => "Name,Sort Order,Training,Description\nDegree,1,No,\nCourse,2,Yes,Short training\n",
    "dossier/employment_types.csv" => "Name,Permanent,Personal,Career Break,Description\nPermanent Employment,Yes,No,No,\nCareer Break,No,No,Yes,Time off\n",
    "dossier/industries.csv" => "Name,Description\nTelecom,\nFinance,Banks and insurers\n",
    "dossier/locations.csv" => "City,Country,Description\nStockholm,Sweden,\nFalun,Sweden,\n",
    "dossier/roles.csv" => "Name,Description\nTester,\nDeveloper,\n",
    "occasions/event_types.csv" => "Name,Icon,Description\nBirthday,cake,Birthday celebrations\nWedding,heart,Weddings\n",
    "occasions/social_media_platforms.csv" => "Name,URL,Logo Filename\nExample Social,https://social.example/,example.png\n"
    }
  end

  def write(path, content)
    dir.join(path).dirname.mkpath
    dir.join(path).write(content)
  end

  def source(*apps)
    sources.each { |path, content| write(path, content) if apps.empty? || apps.include?(path.split("/").first) }
    logo("example.png") if apps.empty? || apps.include?("occasions")
  end

  def logo(name)
    dir.join("occasions/logos").mkpath
    FileUtils.cp(file_fixture("test_image.png"), dir.join("occasions/logos", name))
  end

  def run(app = "all", user: adam, dry_run: false, from: dir)
    described_class.new(app: app, email: user.is_a?(User) ? user.email_address : user, dir: from, dry_run: dry_run).run!
  end

  def row(result, file, line) = result.rows.find { _1["file"] == file && _1["line"] == line }
  def decisions(result) = result.rows.map { _1["decision"] }.tally

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Creates every row of one app's CSVs through the models" do
      source("cookbook")
      result = run("cookbook")

      expect(decisions(result)).to eq("create" => 9)
      expect(Cuisine.find_by!(name: "Swedish")).to have_attributes(flag: "🇸🇪", description: "Recipes from Sweden")
      expect(FoodType.pluck(:icon)).to contain_exactly("soup", "salad", "cake")
      expect(Language.find_by!(code: "el").name).to eq("Greek")
      expect(row(result, "cookbook/cuisines.csv", 3)).to include(
        "block" => "cookbook", "key" => "Swedish", "model" => "Cuisine", "table" => "cuisines",
        "attrs" => { "name" => "Swedish", "flag" => "🇸🇪", "description" => "Recipes from Sweden" }
      )
    end

    it "Loads the committed docs/reference-data: 108 rows, 11 logos, nothing refused" do
      result = run("all", user: sam, from: Rails.root.join("docs/reference-data"))

      expect(decisions(result)).to eq("create" => 108)
      expect([ BlogCategory, Cuisine, FoodType, Language, Dossier::CredentialType, Dossier::EmploymentType,
               Dossier::Industry, Dossier::Location, Dossier::Role, EventType, SocialMediaPlatform ].map(&:count))
        .to eq([ 25, 18, 14, 5, 6, 6, 4, 3, 9, 7, 11 ])
      expect(SocialMediaPlatform.all.map(&:logo)).to all(be_attached)
      expect(result.warnings).to be_empty
    end

    it "Attaches the logo named in Logo Filename" do
      source("occasions")
      result = run("occasions")

      platform = SocialMediaPlatform.find_by!(name: "Example Social")
      expect(platform.url).to eq("https://social.example/")
      expect(platform.logo).to be_attached
      expect(platform.logo.filename.to_s).to eq("example.png")
      expect(row(result, "occasions/social_media_platforms.csv", 2)["attrs"]).to include("logo" => "example.png")
    end

    it "Writes the plan as JSON in the data-import format" do
      source("cookbook")
      out = dir.join("plan.json")
      described_class.write(run("cookbook", dry_run: true), out)

      plan = JSON.parse(out.read)
      expect(plan).to include("import" => "reference-load", "database" => ActiveRecord::Base.connection.current_database)
      expect(plan["dry_run_at"]).to be_present
      expect(plan["rows"].size).to eq(9)
      expect(plan["rows"].first).to eq(
        "block" => "cookbook", "file" => "cookbook/cuisines.csv", "line" => 2, "key" => "Greek", "model" => "Cuisine",
        "table" => "cuisines", "decision" => "create",
        "attrs" => { "name" => "Greek", "flag" => "🇬🇷", "description" => "Recipes from Greece" }
      )
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    before { source("cookbook") }

    it "Refuses Uno User, an app user, and loads nothing" do
      expect { run("cookbook", user: uno) }.to raise_error(described_class::Error, /not an admin/)
      expect(Cuisine.count + FoodType.count + Language.count).to eq(0)
    end

    it "Refuses Charlie Content Creator and loads nothing" do
      expect { run("cookbook", user: charlie) }.to raise_error(described_class::Error, /not an admin/)
      expect(Cuisine.count + FoodType.count + Language.count).to eq(0)
    end

    it "Refuses Pat Pending, Sue Suspended and a suspended admin as not active" do
      suspended_admin = create(:user, :admin, :suspended, first_name: "Adam", last_name: "Admin")

      [ pat, sue, suspended_admin ].each do |user|
        expect { run("cookbook", user: user) }.to raise_error(described_class::Error, /#{Regexp.escape(user.email_address)} is not active/)
      end
      expect(Cuisine.count).to eq(0)
    end

    it "Refuses an email that belongs to nobody, naming it" do
      expect { run("cookbook", user: "nobody@example.com") }
        .to raise_error(described_class::Error, /No user with the email "nobody@example.com"/)
      expect(Cuisine.count + FoodType.count + Language.count).to eq(0)
    end

    it "Refuses a row the model rejects, with its file and line, and still loads the others" do
      write("cookbook/food_types.csv", "Name,Icon,Description\nSoups,soup,Warm bowls\nOdd,not-an-icon,Strange\nPlain,cherry,\n")
      result = run("cookbook")

      expect(row(result, "cookbook/food_types.csv", 3)).to include("decision" => "refuse", "reason" => "Icon is not a valid Lucide icon name")
      expect(row(result, "cookbook/food_types.csv", 4)).to include("decision" => "refuse", "reason" => "Description can't be blank")
      expect(result.refused.map { _1["line"] }).to eq([ 3, 4 ])
      expect(FoodType.pluck(:name)).to eq([ "Soups" ])
      expect(Cuisine.count).to eq(3)
    end

    it "Refuses a row with the wrong number of cells" do
      write("cookbook/cuisines.csv", "Name,Flag,Description\nGreek,🇬🇷,Recipes,from Greece\n")
      result = run("cookbook")

      expect(row(result, "cookbook/cuisines.csv", 2)).to include("decision" => "refuse", "reason" => "Has 4 cells, the header has 3")
      expect(Cuisine.count).to eq(0)
    end

    it "Refuses a Yes/No cell that isn't Yes or No, and a Sort Order that isn't a whole number" do
      source("dossier")
      write("dossier/employment_types.csv", "Name,Permanent,Personal,Career Break,Description\nContract,Maybe,No,No,\n")
      write("dossier/credential_types.csv", "Name,Sort Order,Training,Description\nDegree,first,No,\n")
      result = run("dossier")

      expect(row(result, "dossier/employment_types.csv", 2)["reason"]).to eq(%(Permanent is "Maybe": must be Yes or No))
      expect(row(result, "dossier/credential_types.csv", 2)["reason"]).to eq(%(Sort Order is "first": must be a whole number))
      expect(Dossier::EmploymentType.count + Dossier::CredentialType.count).to eq(0)
    end

    it "Loads nothing from an app whose file header doesn't match its mapping" do
      write("cookbook/cuisines.csv", "Name,Flags,Description\nGreek,🇬🇷,Recipes from Greece\n")

      expect { run("cookbook") }.to raise_error(described_class::Error, %r{cookbook/cuisines.csv: header .*"Flags".*expected Name, Flag, Description})
      expect(Cuisine.count + FoodType.count + Language.count).to eq(0)
    end

    it "Rejects an unknown app name, listing the valid ones" do
      expect { run("recipes") }.to raise_error(described_class::Error, /Unknown app "recipes": chronicle, cookbook, dossier, occasions or all/)
      expect(Cuisine.count + FoodType.count + Language.count).to eq(0)
    end

    it "Loads nothing when a file can't be read or is missing, naming it" do
      write("cookbook/food_types.csv", "Name,Icon,Description\nSoups,soup,\"Warm bowls\n")
      expect { run("cookbook") }.to raise_error(described_class::Error, %r{cookbook/food_types.csv: can't be read})

      write("cookbook/food_types.csv", sources["cookbook/food_types.csv"])
      dir.join("cookbook/languages.csv").delete
      expect { run("cookbook") }.to raise_error(described_class::Error, %r{cookbook/languages.csv: file not found})
      expect(Cuisine.count + FoodType.count + Language.count).to eq(0)
    end

    it "Never updates an existing record: skips it and lists the drift" do
      greek = Cuisine.create!(name: "Greek", flag: "🇬🇷", description: "Food from Greece")
      result = run("cookbook")

      expect(row(result, "cookbook/cuisines.csv", 2)).to include(
        "decision" => "skip_exists", "existing_id" => greek.id,
        "drift" => { "description" => [ "Food from Greece", "Recipes from Greece" ] }
      )
      expect(row(result, "cookbook/cuisines.csv", 2)).not_to have_key("attrs")
      expect(greek.reload.description).to eq("Food from Greece")
    end

    it "Refuses a work folder whose manifest, backup, approvals or log JSON can't be read, naming the file" do
      %w[manifest.json backup.json approvals.json log.json].each do |name|
        write(name, "{ not json")
        expect { described_class.check_work_folder!(dir.join("log.json")) }
          .to raise_error(described_class::Error, /#{Regexp.escape(name)}: can't be read/)
        dir.join(name).delete
      end
    end

    it "Refuses an OUT log under another name that can't be read or has no blocks object, on a real run (Snag #19)" do
      write("log-2.json", "{ not json")
      expect { described_class.check_work_folder!(dir.join("log-2.json")) }
        .to raise_error(described_class::Error, /log-2\.json: can't be read/)

      write("log-2.json", { "blocks" => [] }.to_json)
      expect { described_class.check_work_folder!(dir.join("log-2.json")) }
        .to raise_error(described_class::Error, /log-2\.json: "blocks" must be an object/)
    end

    it "Refuses a work-folder JSON file that isn't an object, and approvals that aren't a list of objects" do
      write("backup.json", "[]")
      expect { described_class.check_work_folder!(dir.join("log.json")) }
        .to raise_error(described_class::Error, /backup\.json: must be a JSON object/)
      dir.join("backup.json").delete

      [ [ "OK chronicle" ], "OK chronicle", [ { "block" => "chronicle" } ] ].each do |approvals|
        write("approvals.json", { "approvals" => approvals }.to_json)
        expect { described_class.check_work_folder!(dir.join("log.json")) }
          .to raise_error(described_class::Error, /approvals\.json: "approvals" must be a list of objects, each with a "quote"/)
      end
      dir.join("approvals.json").delete

      write("log.json", { "blocks" => [] }.to_json)
      expect { described_class.check_work_folder!(dir.join("log.json")) }
        .to raise_error(described_class::Error, /log\.json: "blocks" must be an object/)
    end
  end

  # 3) Alternative Paths ───────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Saves nothing on a dry run, not even a logo blob" do
      source
      real_tables = [ BlogCategory, Cuisine, FoodType, Language, Dossier::CredentialType, Dossier::EmploymentType,
                      Dossier::Industry, Dossier::Location, Dossier::Role, EventType, SocialMediaPlatform,
                      ActiveStorage::Blob, ActiveStorage::Attachment, FriendlyId::Slug ]
      result = nil

      expect { result = run("all", dry_run: true) }.not_to(change { real_tables.map(&:count) })
      expect(decisions(result)).to eq("create" => 24)
      expect(result).to be_dry_run
      expect(result.rows).to all(satisfy { !_1.key?("id") })
    end

    it "Creates nothing when run a second time" do
      source
      run
      result = run

      expect(decisions(result)).to eq("skip_exists" => 24)
      expect(result.rows).to all(satisfy { !_1.key?("drift") })
    end

    it "Loads only the app asked for" do
      source
      run("dossier")

      expect(Dossier::Industry.count + Dossier::Location.count + Dossier::Role.count).to eq(6)
      expect(BlogCategory.count + Cuisine.count + EventType.count + SocialMediaPlatform.count).to eq(0)
    end

    it "Reads the source from another folder, naming files relative to it" do
      work = dir.join("work/source")
      sources.slice("chronicle/blog_categories.csv").each { |path, content| write("work/source/#{path}", content) }
      result = run("chronicle", from: work)

      expect(result.rows.map { _1["file"] }.uniq).to eq([ "chronicle/blog_categories.csv" ])
      expect(BlogCategory.count).to eq(2)
    end

    it "Matches a Location on city and country together" do
      source("dossier")
      write("dossier/locations.csv", "City,Country,Description\nStockholm,Sweden,\nStockholm,USA,\n")
      existing = Dossier::Location.create!(city: "Stockholm", country: "Sweden")
      result = run("dossier")

      expect(row(result, "dossier/locations.csv", 2)).to include("decision" => "skip_exists", "key" => "Stockholm, Sweden", "existing_id" => existing.id)
      expect(row(result, "dossier/locations.csv", 3)).to include("decision" => "create", "key" => "Stockholm, USA")
    end

    it "Returns the saved records with their IDs, and writes them as a log block" do
      source("occasions")
      write("manifest.json", { "import" => "reference-load-2026-12-16" }.to_json)
      write("backup.json", { "path" => "tmp/backups/x.dump", "restore" => "pg_restore -d x tmp/backups/x.dump" }.to_json)
      write("approvals.json", { "approvals" => [ { "block" => "occasions", "database" => described_class.database, "quote" => "OK occasions" } ] }.to_json)
      write("log.json", { "import" => "reference-load", "blocks" => { "chronicle" => { "records" => [] } } }.to_json)
      result = run("occasions")
      described_class.write(result, dir.join("log.json"))

      created = result.rows.select { _1["decision"] == "create" }
      expect(created).to all(include("id", "table"))
      log = JSON.parse(dir.join("log.json").read)
      expect(log).to include("import" => "reference-load-2026-12-16", "backup" => "tmp/backups/x.dump", "restore" => "pg_restore -d x tmp/backups/x.dump")
      expect(log["blocks"].keys).to eq(%w[chronicle occasions])
      block = log["blocks"]["occasions"]
      expect(block).to include("approval" => "OK occasions", "tables" => %w[event_types social_media_platforms],
                               "skipped" => [], "refused" => [], "warnings" => [])
      platform = SocialMediaPlatform.find_by!(name: "Example Social")
      expect(block["records"]).to include(
        include("op" => "create", "table" => "social_media_platforms", "id" => platform.id, "line" => 2),
        include("op" => "attach", "table" => "social_media_platforms", "id" => platform.id,
                "attrs" => { "name" => "logo", "filename" => "example.png" })
      )
      expect(block["records"].count { _1["op"] == "create" }).to eq(3)
    end

    it "Doesn't read a dry run's OUT file, which is overwritten, not merged (Snag #19)" do
      write("plan.json", "{ not json")
      expect(described_class.check_work_folder!(dir.join("plan.json"), dry_run: true)).to be_nil
    end

    it "Accepts a work folder with readable JSON files, or none at all" do
      expect(described_class.check_work_folder!(dir.join("log.json"))).to be_nil
      expect(described_class.check_work_folder!(dir.join("log-2.json"))).to be_nil
      write("manifest.json", { "import" => "x" }.to_json)
      write("approvals.json", { "approvals" => [ { "block" => "chronicle", "quote" => "OK" } ] }.to_json)
      expect(described_class.check_work_folder!(dir.join("log.json"))).to be_nil
    end

    it "Takes the latest approval for the block on this database, and ignores one for another or no database" do
      source("chronicle")
      database = described_class.database
      write("approvals.json", { "approvals" => [
        { "block" => "chronicle", "database" => database, "quote" => "OK first" },
        { "block" => "chronicle", "database" => database, "quote" => "OK latest" },
        { "block" => "chronicle", "database" => "bergstromdomain_rehearsal", "quote" => "OK on rehearsal" },
        { "block" => "chronicle", "quote" => "OK on no database" }
      ] }.to_json)
      described_class.write(run("chronicle"), dir.join("log.json"))

      expect(JSON.parse(dir.join("log.json").read)["blocks"]["chronicle"]["approval"]).to eq("OK latest")
    end

    it "Lists a block whose approval has an empty quote as unapproved, and none on a dry run" do
      source("chronicle")
      write("approvals.json", { "approvals" => [ { "block" => "chronicle", "database" => described_class.database, "quote" => "" } ] }.to_json)
      result = run("chronicle")
      described_class.write(result, dir.join("log.json"))

      expect(described_class.unapproved_blocks(result, dir.join("log.json"))).to eq([ "chronicle" ])
      expect(described_class.unapproved_blocks(Struct.new(:dry_run?).new(true), dir.join("log.json"))).to eq([])
    end

    it "Logs no approval when the only one names no database" do
      source("chronicle")
      write("approvals.json", { "approvals" => [ { "block" => "chronicle", "quote" => "OK on no database" } ] }.to_json)
      described_class.write(run("chronicle"), dir.join("log.json"))

      expect(JSON.parse(dir.join("log.json").read)["blocks"]["chronicle"]["approval"]).to be_nil
    end

    it "Logs skipped and refused rows of a re-run, with no records" do
      source("chronicle")
      run("chronicle")
      write("chronicle/blog_categories.csv", "Name,Icon,Description\nTravel,plane,Posts about travel\nOdd,not-an-icon,Strange\n")
      described_class.write(run("chronicle"), dir.join("log.json"))

      block = JSON.parse(dir.join("log.json").read)["blocks"]["chronicle"]
      expect(block).to include(
        "approval" => nil, "records" => [],
        "skipped" => [ { "file" => "chronicle/blog_categories.csv", "line" => 2, "key" => "Travel", "id" => BlogCategory.find_by!(name: "Travel").id } ],
        "refused" => [ include("line" => 3, "key" => "Odd", "reason" => /Icon is not a valid Lucide icon name/) ]
      )
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    before { source("dossier") }

    it "Matches an existing name ignoring case and surrounding spaces" do
      telecom = Dossier::Industry.create!(name: "Telecom")
      write("dossier/industries.csv", "Name,Description\n telecom ,\n")
      result = run("dossier")

      expect(row(result, "dossier/industries.csv", 2)).to include("decision" => "skip_exists", "existing_id" => telecom.id)
      expect(Dossier::Industry.count).to eq(1)
    end

    it "Refuses a second row with the same key in one file" do
      write("dossier/industries.csv", "Name,Description\nFinance,\nFINANCE,Again\n")
      result = run("dossier")

      expect(row(result, "dossier/industries.csv", 2)["decision"]).to eq("create")
      expect(row(result, "dossier/industries.csv", 3)).to include("decision" => "refuse", "reason" => "Duplicate of line 2")
      expect(Dossier::Industry.count).to eq(1)
    end

    it "Skips blank lines but keeps physical line numbers" do
      write("dossier/industries.csv", "Name,Description\nTelecom,\n\nFinance,\n")
      result = run("dossier")

      expect(result.rows.select { _1["file"] == "dossier/industries.csv" }.map { _1["line"] }).to eq([ 2, 4 ])
    end

    it "Trims values, saves blank cells as nil and notes the trim" do
      write("dossier/industries.csv", "Name,Description\nFinance ,\n")
      result = run("dossier")

      expect(row(result, "dossier/industries.csv", 2)).to include(
        "key" => "Finance", "attrs" => { "name" => "Finance", "description" => nil }, "notes" => [ "spaces trimmed in name" ]
      )
      expect(Dossier::Industry.find_by!(name: "Finance").description).to be_nil
    end

    it "Creates a platform whose logo file is missing, with a warning" do
      write("occasions/event_types.csv", sources["occasions/event_types.csv"])
      write("occasions/social_media_platforms.csv", "Name,URL,Logo Filename\nNo Logo,https://nologo.example/,gone.png\n")
      result = run("occasions")

      expect(row(result, "occasions/social_media_platforms.csv", 2)).to include(
        "decision" => "create", "notes" => [ "logo file not found: logos/gone.png" ]
      )
      expect(result.warnings).to eq([ "occasions/social_media_platforms.csv line 2: logo file not found: logos/gone.png" ])
      expect(SocialMediaPlatform.find_by!(name: "No Logo").logo).not_to be_attached
    end

    it "Doesn't attach a logo to an existing platform that has none" do
      source("occasions")
      platform = SocialMediaPlatform.create!(name: "Example Social", url: "https://social.example/")
      result = run("occasions")

      expect(row(result, "occasions/social_media_platforms.csv", 2)).to include(
        "decision" => "skip_exists", "drift" => { "logo" => [ nil, "example.png" ] }
      )
      expect(platform.reload.logo).not_to be_attached
    end

    it "Rolls back only its own app when an unexpected error stops it" do
      source
      allow_any_instance_of(Cuisine).to receive(:save).and_raise(RuntimeError, "disk full")

      expect { run("all") }.to raise_error(described_class::Error) { |error|
        expect(error.message).to match(/cookbook: nothing saved \(RuntimeError: disk full\)/)
        expect(error.result.rows.map { _1["block"] }.uniq).to eq(%w[chronicle])
      }
      expect(BlogCategory.count).to eq(2)
      expect(Cuisine.count + FoodType.count + Language.count).to eq(0)
    end

    it "Says a block was saved, and keeps it in the result, when a step after its commit fails" do
      source
      allow_any_instance_of(ActiveStorage::Attached::Changes::CreateOne).to receive(:upload).and_raise(RuntimeError, "storage gone")

      expect { run("all") }.to raise_error(described_class::Error) { |error|
        expect(error.message).to match(/occasions: saved, but a step after the commit failed \(RuntimeError: storage gone\)/)
        expect(error.message).not_to match(/nothing saved/)
        expect(error.result.rows.map { _1["block"] }.uniq).to eq(%w[chronicle cookbook dossier occasions])
        expect(error.result.log_blocks.keys).to include("occasions")
        expect(error.cause).to be_a(RuntimeError)
      }
      expect([ EventType.count, SocialMediaPlatform.count ]).to eq([ 2, 1 ])
    end

    it "Doesn't log a logo as attached when its upload failed after the commit, and names it" do
      source("occasions")
      allow_any_instance_of(ActiveStorage::Attached::Changes::CreateOne).to receive(:upload).and_raise(RuntimeError, "storage gone")

      expect { run("occasions") }.to raise_error(described_class::Error) { |error|
        expect(error.message).to match(/occasions: saved, but .*; logo not uploaded: occasions\/social_media_platforms\.csv line 2/)
        block = error.result.log_blocks["occasions"]
        expect(block["records"].map { _1["op"] }).not_to include("attach")
        expect(block["warnings"]).to include(/social_media_platforms\.csv line 2: logo not uploaded/)
      }
    end

    it "Says nothing was saved when a step after the commit fails and the block created nothing" do
      source("chronicle")
      run("chronicle")
      allow_any_instance_of(described_class).to receive(:load_file).and_wrap_original do |original, *args|
        ActiveRecord::Base.current_transaction.after_commit { raise "after commit" }
        original.call(*args)
      end

      expect { run("chronicle") }.to raise_error(described_class::Error) { |error|
        expect(error.message).to match(/chronicle: nothing saved \(RuntimeError: after commit\)/)
        expect(error.result.log_blocks).not_to have_key("chronicle")
      }
      expect(BlogCategory.count).to eq(2)
    end

    it "Says it can't tell whether a block was saved when the check itself fails, naming both errors" do
      source("occasions")
      allow_any_instance_of(ActiveStorage::Attached::Changes::CreateOne).to receive(:upload).and_raise(RuntimeError, "storage gone")
      allow(EventType).to receive(:exists?).and_raise(ActiveRecord::ConnectionNotEstablished, "connection lost")

      expect { run("occasions") }.to raise_error(described_class::Error) { |error|
        expect(error.message).to match(
          /occasions: unknown whether saved \(RuntimeError: storage gone; the check failed: ActiveRecord::ConnectionNotEstablished: connection lost\)/
        )
        expect(error.result).to be_a(described_class::Result)
      }
    end

    it "Keeps flag emoji and Swedish letters as they are" do
      source
      write("dossier/locations.csv", "City,Country,Description\nGöteborg,Sverige,Västra Götaland\n")
      run

      expect(Dossier::Location.find_by!(city: "Göteborg")).to have_attributes(country: "Sverige", description: "Västra Götaland")
      expect(Cuisine.find_by!(name: "Swedish").flag).to eq("🇸🇪")
    end

    it "Reads a file that starts with a byte-order mark" do
      write("dossier/roles.csv", "\uFEFFName,Description\nTester,\n")
      result = run("dossier")

      expect(row(result, "dossier/roles.csv", 2)).to include("decision" => "create", "key" => "Tester")
      expect(Dossier::Role.pluck(:name)).to eq([ "Tester" ])
    end
  end
end
