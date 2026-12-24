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

    it "Checks credentials read from an encrypted file the same way as a Hash" do
      credentials = ActiveSupport::OrderedOptions.new.merge!(postmark: { api_token: "a-token" })
      expect { described_class.check!(credentials, env: {}) }.not_to raise_error
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Refuses a postmark section that has no api_token" do
      expect { described_class.check!({ postmark: {} }, env: {}) }
        .to raise_error(RequiredCredentials::Missing, /postmark\.api_token/)
    end

    it "Still checks when SECRET_KEY_BASE_DUMMY is set but empty" do
      expect { described_class.check!({}, env: { "SECRET_KEY_BASE_DUMMY" => "" }) }
        .to raise_error(RequiredCredentials::Missing)
    end
  end
end
