# lib/tasks/rspec_metrics.rake
namespace :rspec_metrics do
  desc "Push the RSpec test-results summary (written by RspecMetrics::Formatter) to Grafana Cloud"
  task push: :environment do
    require Rails.root.join("lib/rspec_metrics/pusher").to_s
    result = RspecMetrics::Pusher.call
    abort("rspec_metrics:push failed") if result == :failed
  end
end
