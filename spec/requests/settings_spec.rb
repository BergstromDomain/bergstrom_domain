# spec/requests/settings_spec.rb
require "rails_helper"

RSpec.describe "Settings", type: :request do
  let(:uno) { create(:user, first_name: "Uno", last_name: "User") }

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Ends all of Uno's sessions on Delete Account, not only the current one" do
      uno.sessions.create!(user_agent: "Another device", ip_address: "127.0.0.2")
      sign_in_as(uno)
      expect(uno.sessions.count).to eq(2)

      delete settings_path
      expect(response).to redirect_to(root_path)
      expect(flash[:notice]).to eq("Your account has been suspended.")
      expect(uno.reload.status).to eq("suspended")
      expect(uno.sessions.count).to eq(0)
    end

    it "Sends Uno's verification email from Verify Email" do
      sign_in_as(uno)
      expect { post resend_verification_path }.to have_enqueued_mail(UserMailer, :verify_email).with(uno)
      expect(response).to redirect_to(settings_path)
      expect(flash[:notice]).to eq("Verification email sent to #{uno.email_address}.")
    end

    it "Sends a verification email to Uno's new address when he changes it" do
      uno.update!(email_verified_at: Time.current)
      sign_in_as(uno)
      expect { patch settings_path, params: { user: { email_address: "uno.new@example.com" } } }
        .to have_enqueued_mail(UserMailer, :verify_email)
        .with(having_attributes(email_address: "uno.new@example.com"))
      expect(response).to redirect_to(settings_path)
      expect(uno.reload.email_verified_at).to be_nil
      expect(flash[:notice]).to eq("Your details have been updated. Check your inbox to verify your new email address.")
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    # A blank password is ignored by has_secure_password, so without its own check Change Password said
    # "Password updated." and changed nothing (group 13).
    # Spaces only count as blank too: a password of spaces is refused, not saved.
    { "a confirmation" => [ "", "newpassword456" ], "no confirmation" => [ "", "" ],
      "spaces only" => [ "   ", "   " ] }.each do |label, (password, confirmation)|
      it "Refuses a blank new password with #{label}, keeping Uno's password" do
        sign_in_as(uno)
        digest = uno.reload.password_digest
        patch settings_password_path, params: { current_password: "password123", password: password, password_confirmation: confirmation }
        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.body).to include("Password can&#39;t be blank")
        expect(uno.reload.password_digest).to eq(digest)
      end
    end

    it "Sends nothing from Verify Email when Uno's address is already verified" do
      uno.update!(email_verified_at: Time.current)
      sign_in_as(uno)
      expect { post resend_verification_path }.not_to have_enqueued_mail(UserMailer, :verify_email)
      expect(response).to redirect_to(settings_path)
      expect(flash[:notice]).to eq("Your email address is already verified.")
    end

    it "Sends Gary to sign in from Verify Email, sending nothing" do
      expect { post resend_verification_path }.not_to have_enqueued_mail(UserMailer, :verify_email)
      expect(response).to redirect_to(new_session_path)
    end

    it "Sends nothing when Uno changes only his name" do
      uno.update!(email_verified_at: Time.current)
      sign_in_as(uno)
      expect { patch settings_path, params: { user: { first_name: "Unos" } } }
        .not_to have_enqueued_mail(UserMailer, :verify_email)
      expect(uno.reload).to be_email_verified
      expect(flash[:notice]).to eq("Your details have been updated.")
    end

    it "Sends nothing when the new address is already taken" do
      ulrika = create(:user, first_name: "Ulrika", last_name: "User")
      uno.update!(email_verified_at: Time.current)
      sign_in_as(uno)
      expect { patch settings_path, params: { user: { email_address: ulrika.email_address } } }
        .not_to have_enqueued_mail(UserMailer, :verify_email)
      expect(response).to have_http_status(:unprocessable_entity)
      expect(uno.reload).to be_email_verified
    end

    it "Refuses a fourth Verify Email within 15 minutes, sending nothing" do
      sign_in_as(uno)
      # The test cache counts nothing, so the store reports the fourth attempt directly.
      allow(SettingsController.cache_store).to receive(:increment).and_return(4)
      expect { post resend_verification_path }.not_to have_enqueued_mail(UserMailer, :verify_email)
      expect(response).to redirect_to(settings_path)
      expect(flash[:alert]).to eq("Too many requests. Try again in 15 minutes.")
    end

    it "Still sends the third Verify Email within 15 minutes" do
      sign_in_as(uno)
      allow(SettingsController.cache_store).to receive(:increment).and_return(3)
      expect { post resend_verification_path }.to have_enqueued_mail(UserMailer, :verify_email).with(uno)
    end

    it "Sends Gary to sign in on Delete Account, changing no one's status" do
      uno
      delete settings_path
      expect(response).to redirect_to(new_session_path)
      expect(uno.reload.status).to eq("active")
    end

    # Snag #118: every other Settings write sends Gary to sign in too, and saves nothing (Verify Email
    # and Delete Account have their own Gary examples above).
    {
      "update"                    => -> { patch settings_path, params: { user: { first_name: "Gareth" } } },
      "update_password"           => -> { patch settings_password_path, params: { current_password: "password123", password: "new-password1", password_confirmation: "new-password1" } },
      "update_preferences"        => -> { patch settings_preferences_path, params: { user: { start_page: "blog_posts" } } },
      "update_chronicle_settings" => -> { patch settings_chronicle_path, params: { user_app_setting: { start_page: "filter_posts" } } },
      "update_cookbook_settings"  => -> { patch settings_cookbook_path, params: { user_app_setting: { start_page: "cuisines" } } },
      "update_occasions_settings" => -> { patch settings_occasions_path, params: { user_app_setting: { start_page: "people" } } }
    }.each do |action, request|
      it "Sends Gary to sign in on #{action}, saving nothing" do
        uno
        expect { instance_exec(&request) }.not_to change { [ User.maximum(:updated_at), UserAppSetting.count ] }
        expect(response).to redirect_to(new_session_path)
        expect(uno.reload).to have_attributes(first_name: "Uno", start_page: "home")
      end
    end
  end

  # 3) Alternative Paths ──────────────────────────────────────────────────────
  describe "Alternative Paths" do
    # Snag #120: Delete Account ends every session whatever the role, not only Uno's.
    { "Charlie Content Creator" => [ :user, :content_creator ], "Adam Admin" => [ :user, :admin ] }.each do |persona, factory|
      it "Ends every one of #{persona}'s sessions on Delete Account" do
        first, last = persona.split(" ", 2)
        user = create(*factory, first_name: first, last_name: last)
        user.sessions.create!(user_agent: "Another device", ip_address: "127.0.0.2")
        sign_in_as(user)

        delete settings_path
        expect(response).to redirect_to(root_path)
        expect(flash[:notice]).to eq("Your account has been suspended.")
        expect(user.reload).to be_suspended
        expect(user.sessions.count).to eq(0)
      end
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    # White-box: each app's settings page re-renders when Default Visibility isn't one of its choices.
    {
      settings_chronicle_path: "blog_posts",
      settings_cookbook_path:  "recipes",
      settings_occasions_path: "event_tracker"
    }.each do |path_helper, app|
      it "Re-renders #{app} settings for a Default Visibility that isn't a choice, saving nothing" do
        sign_in_as(uno)
        patch public_send(path_helper), params: { user_app_setting: { default_classification: "everyone" } }
        expect(response).to have_http_status(:unprocessable_entity)
        expect(UserAppSetting.where(user: uno, app_name: app)).to be_empty
      end
    end

    it "Sends nothing when Uno types his own address in capitals" do
      uno.update!(email_verified_at: Time.current)
      sign_in_as(uno)
      expect { patch settings_path, params: { user: { email_address: uno.email_address.upcase } } }
        .not_to have_enqueued_mail(UserMailer, :verify_email)
      expect(uno.reload).to be_email_verified
    end

    it "Leaves Ulrika's session alone when Uno deletes his account" do
      ulrika = create(:user, first_name: "Ulrika", last_name: "User")
      ulrika.sessions.create!(user_agent: "Ulrika's device", ip_address: "127.0.0.9")
      sign_in_as(uno)

      delete settings_path
      expect(uno.sessions.count).to eq(0)
      expect(ulrika.sessions.count).to eq(1)
    end
  end
end
