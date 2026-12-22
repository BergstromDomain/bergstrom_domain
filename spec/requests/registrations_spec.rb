# spec/requests/registrations_spec.rb
require "rails_helper"

# Sign-up sends the verification email (Sign-up Block 2).
RSpec.describe "Registrations", type: :request do
  let(:image) { fixture_file_upload("test_image.jpg", "image/jpeg") }

  def sign_up(overrides = {})
    post sign_up_path, params: { user: {
      first_name: "Gary", last_name: "Guest", email_address: "Gary.Guest@example.com",
      password: "password123", password_confirmation: "password123", profile_image: image
    }.merge(overrides) }
  end

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Sends Gary the verification email and tells him to check his inbox" do
      expect { sign_up }.to have_enqueued_mail(UserMailer, :verify_email)
        .with(having_attributes(email_address: "gary.guest@example.com"))
      expect(User.find_by!(email_address: "gary.guest@example.com")).to be_pending
      expect(response).to redirect_to(root_path)
      expect(flash[:notice]).to eq(
        "Your sign up request has been submitted. Check your inbox to verify your email address."
      )
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Sends no email when the request fails validation" do
      expect { sign_up(first_name: "") }.not_to have_enqueued_mail(UserMailer, :verify_email)
      expect(User.count).to eq(0)
      expect(response).to have_http_status(:unprocessable_entity)
    end

    it "Sends no email when the profile image is missing" do
      expect { sign_up(profile_image: nil) }.not_to have_enqueued_mail(UserMailer, :verify_email)
      expect(User.count).to eq(0)
      expect(response).to have_http_status(:unprocessable_entity)
    end
  end

  # 3) Alternative Paths ───────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Sends the email to the address as stored, in lower case" do
      expect { sign_up(email_address: "  GARY.Guest@Example.COM ") }
        .to have_enqueued_mail(UserMailer, :verify_email)
        .with(having_attributes(email_address: "gary.guest@example.com"))
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Refuses a sixth sign-up from the same network within an hour, saving nothing and sending nothing" do
      # The test cache counts nothing, so the store reports the sixth attempt directly.
      allow(RegistrationsController.cache_store).to receive(:increment).and_return(6)
      expect { sign_up }.not_to have_enqueued_mail(UserMailer, :verify_email)
      expect(response).to redirect_to(sign_up_path)
      expect(flash[:alert]).to eq("Too many sign-ups from this network. Try again in an hour.")
      expect(User.count).to eq(0)
    end

    it "Sends no email when the address is already taken" do
      create(:user, email_address: "gary.guest@example.com")
      expect { sign_up }.not_to have_enqueued_mail(UserMailer, :verify_email)
      expect(response).to have_http_status(:unprocessable_entity)
    end
  end
end
