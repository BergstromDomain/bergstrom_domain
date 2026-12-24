# spec/db/seeds_spec.rb

require "rails_helper"

# db:prepare runs db/seeds.rb by itself when it creates a database (Rails 8.1
# DatabaseTasks#prepare_all), and bin/docker-entrypoint runs db:prepare on every
# server start. So on a new production database these seeds run unasked: they
# must create the real admin account only, never the named test personas, whose
# password is in this public repo.
RSpec.describe "db/seeds.rb" do
  let(:credentials) { { admin_email: "Owner@Example.com ", admin_password: "a-long-real-password" } }
  let(:persona_emails) do
    %w[pat.pending sue.suspended uno.user ulrika.user charlie.creator chris.creator curtis.creator
       adam.admin sam.sysadmin].map { "#{_1}@example.com" }
  end

  def in_production
    allow(Rails).to receive(:env).and_return(ActiveSupport::EnvironmentInquirer.new("production"))
  end

  def with_credentials(values)
    allow(Rails.application.credentials).to receive(:[]).and_call_original
    %i[admin_email admin_password admin_first_name admin_last_name].each do |key|
      allow(Rails.application.credentials).to receive(:[]).with(key).and_return(values[key])
    end
  end

  def load_seeds = load Rails.root.join("db/seeds.rb")

  before { in_production }

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Creates only the real admin in production: one active system admin, no persona, no content" do
      with_credentials(credentials)

      load_seeds

      expect(User.count).to eq(1)
      admin = User.sole
      expect(admin).to have_attributes(email_address: "owner@example.com", role: "system_admin", status: "active")
      expect(admin.authenticate("a-long-real-password")).to eq(admin)
      expect(User.where(email_address: persona_emails)).to be_empty
      expect([ Person.count, Event.count, EventType.count, BlogPost.count, Recipe.count, Cuisine.count ]).to all(eq(0))
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Stops with a clear error and creates nobody when admin_email is missing" do
      with_credentials(credentials.except(:admin_email))

      expect { load_seeds }.to raise_error(RuntimeError, /admin_email.*bin\/rails credentials:edit/)
      expect(User.count).to eq(0)
    end

    it "Stops with a clear error and creates nobody when admin_password is missing" do
      with_credentials(credentials.except(:admin_password))

      expect { load_seeds }.to raise_error(RuntimeError, /admin_password.*bin\/rails credentials:edit/)
      expect(User.count).to eq(0)
    end

    it "Stops when admin_password is shorter than 12 characters" do
      with_credentials(credentials.merge(admin_password: "password123"))

      expect { load_seeds }.to raise_error(RuntimeError, /admin_password must be at least 12 characters/)
      expect(User.count).to eq(0)
    end

    it "Stops with a clear error when admin_password is a number in the credentials, short or long" do
      [ 123_456, 123_456_789_012 ].each do |number|
        with_credentials(credentials.merge(admin_password: number))

        expect { load_seeds }.to raise_error(RuntimeError, /admin_password must be text \(quote it in the credentials\)/)
      end
      expect(User.count).to eq(0)
    end
  end

  # 3) Alternative Paths ──────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Still seeds the personas outside production, past the production stop (Snag #18)" do
      allow(Rails).to receive(:env).and_return(ActiveSupport::EnvironmentInquirer.new("development"))
      allow_any_instance_of(ActiveStorage::Attached::One).to receive(:attach) # no seed images needed
      with_credentials(credentials)

      load_seeds

      expect(User.where(email_address: persona_emails).count).to eq(persona_emails.size)
      expect(User.find_by(email_address: "owner@example.com")).to be_system_admin
    end

    it "Uses admin_first_name and admin_last_name from the credentials when they are set" do
      with_credentials(credentials.merge(admin_first_name: "Niklas", admin_last_name: "Bergström"))

      load_seeds

      expect(User.sole).to have_attributes(first_name: "Niklas", last_name: "Bergström")
    end

    it "Is safe to run twice, and keeps a password the admin has since changed" do
      with_credentials(credentials)
      load_seeds
      User.sole.update!(password: "changed-in-the-app")

      expect { load_seeds }.not_to change(User, :count)
      expect(User.sole.authenticate("changed-in-the-app")).to be_truthy
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Names the admin Site Admin when the credentials hold no name" do
      with_credentials(credentials)

      load_seeds

      expect(User.sole).to have_attributes(first_name: "Site", last_name: "Admin")
    end

    it "Makes an existing account with the admin's email an active system admin, without touching its password" do
      with_credentials(credentials)
      create(:user, :pending, email_address: "owner@example.com", password: "their-own-password",
                             password_confirmation: "their-own-password")

      load_seeds

      expect(User.sole).to have_attributes(role: "system_admin", status: "active")
      expect(User.sole.authenticate("their-own-password")).to be_truthy
    end
  end
end
