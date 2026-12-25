# spec/features/auth/resend_verification_spec.rb
require "rails_helper"

# The public Resend Verification Email page, reached from Sign In (Sign-up Block 3).
# Its other refused and edge cases (verified address, blank, case, rate limit) are request specs in
# spec/requests/email_verifications_spec.rb, so this file has no Edge section.
RSpec.describe "Resend Verification Email", type: :feature do
  include ActiveJob::TestHelper
  include ActiveSupport::Testing::TimeHelpers

  let(:pat) { create(:user, first_name: "Pat", last_name: "Pending", status: "pending") }

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Gets Pat a new link after the first expired, and verifies her email with it" do
      expired_link = verify_email_path(token: pat.generate_token_for(:email_verification))
      travel 25.hours

      visit expired_link
      expect(page).to have_content("This link is invalid or has expired.")
      click_link "Resend Verification Email"

      fill_in "Email address", with: pat.email_address
      ActionMailer::Base.deliveries.clear
      perform_enqueued_jobs { click_button "Send Verification Email" }
      expect(page).to have_current_path(new_session_path)
      expect(page).to have_css("[data-testid='flash-notice']",
                               text: "If an account with that address is waiting for verification, we've sent a new link.")

      expect(ActionMailer::Base.deliveries.size).to eq(1)
      link = ActionMailer::Base.deliveries.last.text_part.body.to_s[%r{http\S+/verify_email/\S+}]
      visit URI.parse(link).request_uri
      expect(page).to have_content("Your email address is verified.")
      expect(pat.reload).to be_email_verified
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    # Snag #130: an unknown address gets exactly Pat's answer, so the page doesn't reveal who has an account.
    it "Gives an unknown address the same answer as Pat's, and sends nothing" do
      visit new_email_verification_path
      fill_in "Email address", with: "nobody@example.com"
      expect { click_button "Send Verification Email" }.not_to have_enqueued_mail(UserMailer, :verify_email)

      expect(page).to have_current_path(new_session_path)
      expect(page).to have_css("[data-testid='flash-notice']",
                               text: "If an account with that address is waiting for verification, we've sent a new link.")
    end
  end

  # 3) Alternative Paths ───────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Reaches the Resend page from Sign In, with its field, Send and Cancel" do
      visit new_session_path
      click_link "Resend verification email"

      expect(page).to have_current_path(new_email_verification_path)
      expect(page).to have_field("Email address")
      expect(page).to have_button("Send Verification Email")
      expect(page).to have_link("Cancel", href: new_session_path)
    end
  end
end
