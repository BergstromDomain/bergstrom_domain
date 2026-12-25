# spec/lib/required_credentials_spec.rb
require "rails_helper"

# Production refuses to start without the credentials it can't work without (Snag #133): without
# postmark.api_token every email fails in the background while users are told to check their inbox.
# The asset build (SECRET_KEY_BASE_DUMMY=1, no credentials) must still work.
RSpec.describe RequiredCredentials do
  let(:with_token) { { postmark: { api_token: "a-token" } } }

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Lets production start when the Postmark API token is in the credentials" do
      expect { described_class.check!(with_token, env: {}) }.not_to raise_error
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Refuses to start without the Postmark API token, naming the key and the runbook" do
      expect { described_class.check!({}, env: {}) }
        .to raise_error(RequiredCredentials::Missing, /postmark\.api_token.*BergstromDomain_Feature_Sign_Up_Verification\.md/m)
    end

    it "Refuses a blank token" do
      expect { described_class.check!({ postmark: { api_token: " " } }, env: {}) }
        .to raise_error(RequiredCredentials::Missing, /postmark\.api_token/)
    end
  end

  # 3) Alternative Paths ───────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Skips the check for the asset build, which runs with SECRET_KEY_BASE_DUMMY and no credentials" do
      expect { described_class.check!({}, env: { "SECRET_KEY_BASE_DUMMY" => "1" }) }.not_to raise_error
    end

    it "Reads the real environment when none is passed, so the Dockerfile's asset build is let through" do
      allow(ENV).to receive(:[]).and_call_original
      allow(ENV).to receive(:[]).with("SECRET_KEY_BASE_DUMMY").and_return("1")
      expect { described_class.check!({}) }.not_to raise_error
    end

    it "Checks real encrypted credentials the same way as a Hash" do
      dir = Pathname(Dir.mktmpdir)
      key = ActiveSupport::EncryptedConfiguration.generate_key
      (dir / "test.key").write(key)
      encrypted = lambda do |yaml|
        config = ActiveSupport::EncryptedConfiguration.new(config_path: dir / "test.yml.enc", key_path: dir / "test.key",
                                                          env_key: "UNUSED_TEST_KEY", raise_if_missing_key: true)
        config.write(yaml)
        config
      end

      expect { described_class.check!(encrypted.call("postmark:\n  api_token: a-token\n"), env: {}) }.not_to raise_error
      expect { described_class.check!(encrypted.call("other: 1\n"), env: {}) }
        .to raise_error(RequiredCredentials::Missing, /postmark\.api_token/)
    ensure
      FileUtils.rm_rf(dir) if dir
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Refuses a postmark section that has no api_token" do
      expect { described_class.check!({ postmark: {} }, env: {}) }
        .to raise_error(RequiredCredentials::Missing, /postmark\.api_token/)
    end

    it "Points at a runbook that exists and at the master key, for when the credentials can't be decrypted" do
      expect(Rails.root.join(RequiredCredentials::RUNBOOK_PATH)).to exist
      expect { described_class.check!({}, env: {}) }.to raise_error(RequiredCredentials::Missing, /RAILS_MASTER_KEY/)
    end

    it "Still checks when SECRET_KEY_BASE_DUMMY is set but empty" do
      expect { described_class.check!({}, env: { "SECRET_KEY_BASE_DUMMY" => "" }) }
        .to raise_error(RequiredCredentials::Missing)
    end

    # Snag #152: only the asset build's exact value skips the check, so a stray "0" or "true" left in a
    # deploy's environment can't quietly switch it off.
    it "Still checks when SECRET_KEY_BASE_DUMMY is anything but the asset build's 1" do
      %w[0 true yes 11].each do |value|
        expect { described_class.check!({}, env: { "SECRET_KEY_BASE_DUMMY" => value }) }
          .to raise_error(RequiredCredentials::Missing), "SECRET_KEY_BASE_DUMMY=#{value} skipped the check"
      end
    end
  end
end
