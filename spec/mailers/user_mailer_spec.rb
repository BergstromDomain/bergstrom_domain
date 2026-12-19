# spec/mailers/user_mailer_spec.rb
require "rails_helper"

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
  end
end
