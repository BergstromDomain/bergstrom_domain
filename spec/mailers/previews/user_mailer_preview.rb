# spec/mailers/previews/user_mailer_preview.rb
# Previews at /rails/mailers in development. Builds a made-up user and saves nothing: the development
# database holds real accounts, whose addresses must never end up in a preview or a screenshot.
class UserMailerPreview < ActionMailer::Preview
  def verify_email
    UserMailer.verify_email(User.new(first_name: "Gary", last_name: "Guest", email_address: "gary.guest@example.com"))
  end
end
