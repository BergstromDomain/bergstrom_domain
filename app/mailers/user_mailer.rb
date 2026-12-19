# app/mailers/user_mailer.rb
class UserMailer < ApplicationMailer
  def approved(user)
    @user = user
    mail subject: "Your account has been approved", to: user.email_address
  end

  # Takes the address and name, not the User: the account is removed before the email is sent,
  # so a queued job couldn't load the User any more.
  def rejected(email_address:, first_name:)
    @first_name = first_name
    mail subject: "Your registration request", to: email_address
  end

  def suspended(user)
    @user = user
    mail subject: "Your account has been suspended", to: user.email_address
  end
end
