# spec/models/user_email_verification_spec.rb
require "rails_helper"

# The email verification token and state on User (Sign-up Block 2).
RSpec.describe User, type: :model do
  include ActiveSupport::Testing::TimeHelpers

  let(:pat) { create(:user, first_name: "Pat", last_name: "Pending", status: "pending") }

  def token_for(user) = user.generate_token_for(:email_verification)
  def find_by(token)  = User.find_by_token_for(:email_verification, token)

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Finds Pat from her verification token" do
      expect(find_by(token_for(pat))).to eq(pat)
    end

    it "Marks Pat's email as verified" do
      freeze_time do
        pat.verify_email!
        expect(pat.reload.email_verified_at).to eq(Time.current)
        expect(pat).to be_email_verified
      end
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Finds nobody from a tampered token" do
      token = token_for(pat)
      tampered = token.sub(/.\z/) { |c| c == "A" ? "B" : "A" }
      expect(find_by(tampered)).to be_nil
    end

    it "Finds nobody from a token older than 24 hours" do
      token = token_for(pat)
      travel 24.hours + 1.minute
      expect(find_by(token)).to be_nil
    end

    it "Finds nobody from a token made before the email address changed" do
      token = token_for(pat)
      pat.update!(email_address: "pat.new@example.com")
      expect(find_by(token)).to be_nil
    end

    it "Isn't verified until verify_email! is called" do
      expect { pat.verify_email! }.to change(pat, :email_verified?).from(false).to(true)
    end
  end

  # 3) Alternative Paths ───────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Finds Pat from a token made just inside 24 hours" do
      token = token_for(pat)
      travel 23.hours + 59.minutes
      expect(find_by(token)).to eq(pat)
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Keeps the first verification time when verify_email! is called again" do
      pat.verify_email!
      first = pat.reload.email_verified_at
      travel 1.hour
      pat.verify_email!
      expect(pat.reload.email_verified_at).to eq(first)
    end
  end
end
