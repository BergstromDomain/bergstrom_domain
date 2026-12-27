# spec/requests/passwords_spec.rb
require "rails_helper"

# Password reset requests: the rate limit (Snag #126) and the routes the controller really has (Core
# Snags group 8). The pages themselves are covered by spec/features/auth/forgot_password_spec.rb and
# reset_password_spec.rb.
RSpec.describe "Passwords", type: :request do
  let(:uno) { create(:user, first_name: "Uno", last_name: "User") }

  def routes = Rails.application.routes

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Sends Uno the reset email and back to sign in" do
      expect { post passwords_path, params: { email_address: uno.email_address } }
        .to have_enqueued_mail(PasswordsMailer, :reset).with(uno)
      expect(response).to redirect_to(new_session_path)
      expect(flash[:notice]).to eq("Password reset instructions sent (if user with that email address exists).")
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    # A blank password is ignored by has_secure_password, so without its own check the reset said
    # "Password has been reset." and ended every session while the password stayed the same (group 13).
    # Spaces only count as blank too: a password of spaces is refused, not saved.
    { "a confirmation" => [ "", "newpassword456" ], "no confirmation" => [ "", "" ],
      "spaces only" => [ "   ", "   " ] }.each do |label, (password, confirmation)|
      it "Refuses a blank new password with #{label}, keeping Uno's password and sessions" do
        uno.sessions.create!
        digest = uno.password_digest
        token = uno.password_reset_token
        put password_path(token), params: { password: password, password_confirmation: confirmation }
        expect(response).to redirect_to(edit_password_path(token))
        expect(flash[:alert]).to eq("Enter a new password.")
        expect(uno.reload.password_digest).to eq(digest)
        expect(uno.sessions.count).to eq(1)
      end
    end

    it "Refuses a new password sent with an invalid reset token, changing nothing" do
      digest = uno.password_digest
      put password_path("invalidtoken"), params: { password: "newpassword456", password_confirmation: "newpassword456" }
      expect(response).to redirect_to(new_password_path)
      expect(flash[:alert]).to eq("Password reset link is invalid or has expired.")
      expect(uno.reload.password_digest).to eq(digest)
    end

    # The reset has no index, show or destroy action, so they aren't routed (a request for one already
    # gave a 404, which is why this checks the routes, not a response).
    { "GET /passwords" => [ "/passwords", :get ], "GET /passwords/:token" => [ "/passwords/abc", :get ],
      "DELETE /passwords/:token" => [ "/passwords/abc", :delete ] }.each do |name, (path, verb)|
      it "Doesn't route #{name}, which has no action" do
        expect { routes.recognize_path(path, method: verb) }.to raise_error(ActionController::RoutingError)
      end
    end
  end

  # 3) Alternative Paths ──────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Still routes asking for a reset and setting the new password" do
      expect(routes.recognize_path("/passwords/new", method: :get)).to include(action: "new")
      expect(routes.recognize_path("/passwords", method: :post)).to include(action: "create")
      expect(routes.recognize_path("/passwords/abc/edit", method: :get)).to include(action: "edit", token: "abc")
      expect(routes.recognize_path("/passwords/abc", method: :patch)).to include(action: "update", token: "abc")
      expect(routes.recognize_path("/passwords/abc", method: :put)).to include(action: "update", token: "abc")
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    # The test cache counts nothing, so the store reports the attempt number directly (as in
    # spec/requests/registrations_spec.rb).
    it "Refuses an 11th reset request within 3 minutes with \"Try again later.\", sending no email" do
      allow(PasswordsController.cache_store).to receive(:increment).and_return(11)
      expect { post passwords_path, params: { email_address: uno.email_address } }
        .not_to have_enqueued_mail(PasswordsMailer, :reset)
      expect(response).to redirect_to(new_password_path)
      expect(flash[:alert]).to eq("Try again later.")
    end

    it "Still sends the 10th reset request within 3 minutes" do
      allow(PasswordsController.cache_store).to receive(:increment).and_return(10)
      expect { post passwords_path, params: { email_address: uno.email_address } }
        .to have_enqueued_mail(PasswordsMailer, :reset)
      expect(response).to redirect_to(new_session_path)
    end
  end
end
