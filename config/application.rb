require_relative "boot"

require "rails/all"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module BergstromDomain
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.1

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    # rspec_metrics is test tooling (it needs RSpec): production eager-loads lib/, so it stays out and is
    # required where it's used (the specs, the rspec_metrics:push task, CI's --format).
    config.autoload_lib(ignore: %w[assets tasks rspec_metrics])

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    config.time_zone = "Australia/Brisbane"
    # config.eager_load_paths << Rails.root.join("extras")
    config.active_storage.variant_processor = :vips
    config.active_record.schema_format = :sql
    # deliver_later retries temporary Postmark and network errors (app/jobs/mail_delivery_job.rb, Snag #134).
    config.action_mailer.delivery_job = "MailDeliveryJob"
    # Mission Control Jobs (/system_admin/jobs) sits behind the System Admin check and the app's own
    # sign-in, not a separate HTTP password (Snags #129, #131, #135).
    config.mission_control.jobs.base_controller_class = "SystemAdmin::BaseController"
    config.mission_control.jobs.http_basic_auth_enabled = false
    # Read Solid Queue (production's adapter) in every environment, so the specs test what production
    # shows; without it, test and development would register the async adapter, which has no failed jobs.
    config.mission_control.jobs.adapters = [ :solid_queue ]
  end
end
