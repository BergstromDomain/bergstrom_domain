# spec/rails_helper.rb

# SimpleCov — must be loaded first, before any application code
require "simplecov"
SimpleCov.start "rails" do
  skip "/spec/"
  skip "/config/"
  skip "app/jobs/application_job.rb"
  skip "app/mailers/application_mailer.rb"
  skip "app/controllers/passwords_controller.rb"
  minimum_coverage 90 if ENV["COVERAGE"]
end

require "spec_helper"
ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
abort("The Rails environment is running in production mode!") if Rails.env.production?
require "rspec/rails"
require "capybara/rails"
require "capybara/rspec"
require "shoulda/matchers"
require "database_cleaner/active_record"

Dir[Rails.root.join("spec/support/**/*.rb")].sort.each { |f| require f }

begin
  ActiveRecord::Migration.maintain_test_schema!
rescue ActiveRecord::PendingMigrationError => e
  abort e.to_s.strip
end

RSpec.configure do |config|
  config.use_transactional_fixtures = false
  config.infer_spec_type_from_file_location!
  config.filter_rails_from_backtrace!

  config.include FactoryBot::Syntax::Methods
  config.include AuthenticationHelpers, type: :feature
  config.include RequestAuthenticationHelpers, type: :request
  config.include JsClickHelper, type: :feature
  config.include TrixHelper, type: :feature
  config.include DossierDateHelper, type: :feature

  # Database cleaning
  # - js examples: the browser talks to a Puma thread with its own connection,
  #   so their data must be committed, and is truncated afterwards.
  # - Everything else: one transaction on a *pinned* connection, rolled back
  #   afterwards. This replaces DatabaseCleaner's :transaction strategy, whose
  #   transaction is not joinable: Rails 8.1 hands such a connection back to the
  #   pool at the end of every request (ConnectionPool::ExecutorHooks), so a
  #   feature example's next query could run on another connection that cannot
  #   see its rows. pin_connection!/unpin_connection! are the calls Rails' own
  #   transactional fixtures make; spec/features/database_isolation_spec.rb
  #   fails if this stops working.
  config.before(:suite) { DatabaseCleaner.clean_with(:truncation) }
  config.before(:each) do |example|
    if example.metadata[:js]
      DatabaseCleaner.strategy = :truncation
      DatabaseCleaner.start
    else
      ActiveRecord::Base.connection_pool.pin_connection!(false)
    end
  end
  config.after(:each) do |example|
    if example.metadata[:js]
      DatabaseCleaner.clean
    else
      ActiveRecord::Base.connection_pool.unpin_connection!
    end
  end
end

Shoulda::Matchers.configure do |config|
  config.integrate do |with|
    with.test_framework :rspec
    with.library :rails
  end
end
