# spec/mailers/user_mailer_spec.rb
require "rails_helper"
require Rails.root.join("spec/mailers/previews/user_mailer_preview")

RSpec.describe UserMailer, type: :mailer do
  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Writes the rejection email from an address and a first name, with no User needed" do
      mail = UserMailer.rejected(email_address: "pat@example.com", first_name: "Pat")

      expect(mail.to).to eq([ "pat@example.com" ])
      expect(mail.subject).to eq("Your registration request")
      expect(mail.html_part.body.to_s).to include("Hi Pat,")
      expect(mail.text_part.body.to_s).to include("Hi Pat,")
    end

    it "Writes the verification email to the new address, with a link that verifies it" do
      pat = create(:user, first_name: "Pat", last_name: "Pending", status: "pending")
      mail = UserMailer.verify_email(pat)

      expect(mail.to).to eq([ pat.email_address ])
      expect(mail.from).to eq([ "no-reply@bergstromdomain.com" ])
      expect(mail.subject).to eq("Verify your email address")
      [ mail.html_part.body.to_s, mail.text_part.body.to_s ].each do |body|
        expect(body).to include("Hi Pat,")
        expect(body).to include("24 hours")
        token = body[%r{/verify_email/([^"\s<]+)}, 1]
        expect(User.find_by_token_for(:email_verification, CGI.unescape(token))).to eq(pat)
      end
    end

    it "Writes the approval email to the approved user" do
      uno = create(:user, first_name: "Uno", last_name: "User")
      mail = UserMailer.approved(uno)
      expect(mail.to).to eq([ uno.email_address ])
      expect(mail.subject).to eq("Your account has been approved")
      expect(mail.text_part.body.to_s).to include("Hi Uno,")
    end

    it "Writes the suspension email to the suspended user" do
      sue = create(:user, first_name: "Sue", last_name: "Suspended", status: "suspended")
      mail = UserMailer.suspended(sue)
      expect(mail.to).to eq([ sue.email_address ])
      expect(mail.subject).to eq("Your account has been suspended")
      expect(mail.text_part.body.to_s).to include("Hi Sue,")
    end

    it "Writes the new-sign-up email to a System Admin, with the request and a link to it" do
      sam = create(:user, :system_admin, first_name: "Sam", last_name: "SysAdmin")
      pat = create(:user, first_name: "Pat", last_name: "Pending", status: "pending",
                          message_to_admin: "Ulrika told me about the site.")
      mail = UserMailer.new_sign_up(admin: sam, user: pat)

      expect(mail.to).to eq([ sam.email_address ])
      expect(mail.subject).to eq("A sign-up is waiting for approval")
      [ mail.html_part.body.to_s, mail.text_part.body.to_s ].each do |body|
        expect(body).to include("Hi Sam,")
        expect(body).to include("Pat Pending")
        expect(body).to include(pat.email_address)
        expect(body).to include("Ulrika told me about the site.")
        expect(body).to include("/system_admin/users/#{pat.id}")
      end
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Gives each user a different link" do
      pat = create(:user, first_name: "Pat", last_name: "Pending", status: "pending")
      uno = create(:user, first_name: "Uno", last_name: "User")
      expect(UserMailer.verify_email(pat).text_part.body.to_s)
        .not_to include(UserMailer.verify_email(uno).text_part.body.to_s[%r{/verify_email/\S+}])
    end
  end

  # 3) Alternative Paths ───────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Sends the approval and suspension emails from the no-reply address too" do
      uno = create(:user, first_name: "Uno", last_name: "User")
      expect(UserMailer.approved(uno).from).to eq([ "no-reply@bergstromdomain.com" ])
      expect(UserMailer.suspended(uno).from).to eq([ "no-reply@bergstromdomain.com" ])
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Escapes HTML in Pat's Message to Admin" do
      sam = create(:user, :system_admin, first_name: "Sam", last_name: "SysAdmin")
      pat = create(:user, first_name: "Pat", last_name: "Pending", status: "pending",
                          message_to_admin: "<script>alert(1)</script>")
      html = UserMailer.new_sign_up(admin: sam, user: pat).html_part.body.to_s
      expect(html).to include("&lt;script&gt;")
      expect(html).not_to include("<script>")
    end

    it "Writes the new-sign-up email without a Message line when Pat left none" do
      sam = create(:user, :system_admin, first_name: "Sam", last_name: "SysAdmin")
      pat = create(:user, first_name: "Pat", last_name: "Pending", status: "pending", message_to_admin: nil)
      mail = UserMailer.new_sign_up(admin: sam, user: pat)
      expect(mail.text_part.body.to_s).not_to include("Message to Admin")
      expect(mail.html_part.body.to_s).not_to include("Message to Admin")
    end

    it "Previews the verification email with a made-up example.com user, not a real one" do
      mail = UserMailerPreview.new.verify_email
      expect(mail.to).to eq([ "gary.guest@example.com" ])
      expect(User.count).to eq(0)
    end
  end
end
