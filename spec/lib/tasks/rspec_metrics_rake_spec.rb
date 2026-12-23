# spec/lib/tasks/rspec_metrics_rake_spec.rb
require "rails_helper"
require "rake"

# rspec_metrics:push sends CI's test results to Grafana. Since lib/rspec_metrics left autoloading (the
# production boot fix, 2026-12-23), the task's own require is what loads the pusher; CI runs it with
# continue-on-error, so a broken task would only show as a dashboard with no new data.
RSpec.describe "rake rspec_metrics:push" do
  before(:all) { Rails.application.load_tasks unless Rake::Task.task_defined?("rspec_metrics:push") }
  after { Rake::Task["rspec_metrics:push"].reenable }

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Runs without pushing when there's no summary file" do
      missing = Rails.root.join("tmp/no-such-summary-#{SecureRandom.hex(4)}.json").to_s
      stub_const("ENV", ENV.to_h.merge("RSPEC_METRICS_SUMMARY_PATH" => missing))
      expect { Rake::Task["rspec_metrics:push"].invoke }.to output(/nothing to push/).to_stderr
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Stops with an error when the push fails" do
      allow(RspecMetrics::Pusher).to receive(:call).and_return(:failed)
      expect { Rake::Task["rspec_metrics:push"].invoke }.to raise_error(SystemExit)
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Requires a pusher file that exists (the task, not autoloading, loads it)" do
      task_source = Rails.root.join("lib/tasks/rspec_metrics.rake").read
      required = task_source[%r{require Rails\.root\.join\("([^"]+)"\)}, 1]
      expect(required).to eq("lib/rspec_metrics/pusher")
      expect(Rails.root.join("#{required}.rb")).to exist
    end
  end
end
