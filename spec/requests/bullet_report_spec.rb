# spec/requests/bullet_report_spec.rb

require "rails_helper"

# BULLET_REPORT=tmp/<file> runs every request spec (and non-JS feature spec)
# with Bullet on but not raising, and writes each warning to that file as one
# JSON line. These examples drive the same code through
# BulletReport.recording_to, so they don't depend on the variable being set,
# and opt out of the suite-wide recording so they behave the same with it.
RSpec.describe "Bullet report mode", type: :request, bullet_report: false, bullet_guard: false do
  let(:report) { Rails.root.join("tmp", "bullet_report_spec_#{Process.pid}.jsonl") }
  let(:warnings) { report.exist? ? report.readlines.map { |line| JSON.parse(line) } : [] }

  # Home is a plain page; stubbing its action seeds a real N+1 inside a request.
  def seed_n_plus_one_on_home
    allow_any_instance_of(PagesController).to receive(:home) do
      BlogPost.all.each { |post| post.user.email_address }
    end
  end

  before { create_list(:blog_post, 2) }

  after { FileUtils.rm_f(report) }

  # start! and the counter examples set the suite-wide counter: put it back for a BULLET_REPORT run's summary.
  around do |example|
    counted = BulletReport.recorded_examples
    example.run
  ensure
    BulletReport.recorded_examples = counted
  end

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Writes a request's N+1 to the report and lets the example pass" do
      seed_n_plus_one_on_home

      BulletReport.recording_to(report) { get root_path }

      expect(response).to have_http_status(:ok)
      expect(warnings.size).to eq(1)
      expect(warnings.first).to include(
        "kind" => "USE",
        "model" => "BlogPost",
        "associations" => [ "user" ],
        "url" => "GET /",
        "example" => a_string_starting_with("./spec/requests/bullet_report_spec.rb:")
      )
      expect(warnings.first["description"]).to include("Writes a request's N+1")
      expect(warnings.first["call_stack"]).to include(a_string_including("spec/requests/bullet_report_spec.rb"))
    end

    it "Starts the report empty before the suite and sums it up after (Snag #15)" do
      report.write("left over from an earlier run\n")

      BulletReport.start!(report)
      expect(report.read).to eq("")
      expect(BulletReport.recorded_examples).to eq(0)

      BulletReport.recorded_examples = 2
      report.write(%({"kind":"USE"}\n))
      expect(BulletReport.finish!(report))
        .to eq([ "Bullet report: 1 warning(s) from 2 recorded example(s) written to #{report.relative_path_from(Rails.root)}" ])
    end

    it "Writes an unused eager load from plain code as AVOID" do
      BulletReport.recording_to(report) do
        Bullet.start_request
        BlogPost.includes(:user).to_a
        Bullet.end_request
      end

      expect(warnings.map { |w| w.values_at("kind", "model", "associations") })
        .to eq([ [ "AVOID", "BlogPost", [ "user" ] ] ])
      expect(warnings.first["call_stack"]).to include(a_string_including("spec/requests/bullet_report_spec.rb"))
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Leaves Bullet off and writes nothing when not recording" do
      seed_n_plus_one_on_home

      get root_path
      # A warning raised outside recording (end_request runs the report hook): nothing is written.
      expect { without_n_plus_one_queries { BlogPost.all.each { |post| post.user.email_address } } }
        .to raise_error(Bullet::Notification::UnoptimizedQueryError)

      expect(response).to have_http_status(:ok)
      expect(Bullet.enable?).to be(false)
      expect(report).not_to exist
    end

    it "Refuses a report file outside tmp/" do
      expect { BulletReport.resolve("/etc/bullet.jsonl") }.to raise_error(ArgumentError, /tmp/)
      expect { BulletReport.resolve("tmp/../log/bullet.jsonl") }.to raise_error(ArgumentError, /tmp/)
      expect { BulletReport.resolve("tmpfoo/bullet.jsonl") }.to raise_error(ArgumentError, /tmp/)
    end

    it "Doesn't record JS feature specs or groups tagged bullet_report: false" do
      expect(BulletReport.record?(type: :feature, js: true)).to be(false)
      expect(BulletReport.record?(type: :request, bullet_report: false)).to be(false)
      expect(BulletReport.record?(type: :model)).to be(false)
    end
  end

  # 3) Alternative Paths ───────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Still raises inside without_n_plus_one_queries, then records again after the block" do
      seed_n_plus_one_on_home

      BulletReport.recording_to(report) do
        expect {
          without_n_plus_one_queries { BlogPost.all.each { |post| post.user.email_address } }
        }.to raise_error(Bullet::Notification::UnoptimizedQueryError)

        expect(Bullet.enable?).to be(true)
        get root_path
      end

      expect(response).to have_http_status(:ok)
      expect(warnings.map { |w| w["url"] }).to eq([ nil, "GET /" ])
    end

    it "Writes a size on an unloaded has_many as COUNTER_CACHE (Snag #16)" do
      BulletReport.recording_to(report) do
        Bullet.start_request
        BlogPost.includes(:user).each { |post| post.user.blog_posts.size }
        Bullet.end_request
      end

      expect(warnings.map { |w| w["kind"] }).to include("COUNTER_CACHE")
    end

    it "Records request specs and non-JS feature specs" do
      expect(BulletReport.record?(type: :request)).to be(true)
      expect(BulletReport.record?(type: :feature)).to be(true)
    end

    it "Writes the query string as part of the request" do
      seed_n_plus_one_on_home

      BulletReport.recording_to(report) { get root_path, params: { q: "x" } }

      expect(warnings.map { |w| w["url"] }).to eq([ "GET /?q=x" ])
    end

    it "Keeps raising when recording starts inside without_n_plus_one_queries" do
      expect {
        without_n_plus_one_queries do
          BulletReport.recording_to(report) { nil }
          BlogPost.all.each { |post| post.user.email_address }
        end
      }.to raise_error(Bullet::Notification::UnoptimizedQueryError)
    end

    it "Resolves a path relative to the app root" do
      expect(BulletReport.resolve("tmp/bullet.jsonl")).to eq(Rails.root.join("tmp", "bullet.jsonl"))
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Switches Bullet off again after recording, even when the block raises" do
      expect { BulletReport.recording_to(report) { raise "boom" } }.to raise_error("boom")

      expect(Bullet.enable?).to be(false)
      expect(BulletReport.recording?).to be(false)
    end

    it "Safelists the ActiveStorage blob false positive once while recording" do
      Bullet.clear_safelist # other examples leave it set: start from nothing

      BulletReport.recording_to(report) { BulletReport.recording_to(report) { nil } }

      expect(Bullet.get_safelist_associations(:unused_eager_loading, "ActiveStorage::Attachment"))
        .to eq([ :blob, "blob" ]) # Bullet lists each entry as symbol and string: one entry
    end

    it "Clears Bullet's request state even when writing the report fails" do
      allow(File).to receive(:open).and_call_original
      allow(File).to receive(:open).with(report, "a").and_raise(Errno::ENOSPC)

      BulletReport.recording_to(report) do
        Bullet.start_request
        BlogPost.includes(:user).to_a
        expect { Bullet.end_request }.to raise_error(Errno::ENOSPC)
        expect(Bullet.start?).to be_falsey
      end
    end

    it "Says no example was recorded when none was (Snag #15)" do
      BulletReport.start!(report)

      expect(BulletReport.finish!(report)).to eq([
        "Bullet report: 0 warning(s) from 0 recorded example(s) written to #{report.relative_path_from(Rails.root)}",
        "Bullet report: no example was recorded (only request and non-JS feature specs are)"
      ])
    end

    it "Writes nothing for a request without warnings" do
      BulletReport.recording_to(report) { get root_path }

      expect(response).to have_http_status(:ok)
      expect(warnings).to be_empty
    end
  end
end
