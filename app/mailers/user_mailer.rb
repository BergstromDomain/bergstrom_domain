# app/mailers/user_mailer.rb
class UserMailer < ApplicationMailer
  # Sent on sign-up. The token is made when the email is written, so it is valid for 24 hours from then.
  def verify_email(user)
    @user  = user
    @url   = verify_email_url(token: user.generate_token_for(:email_verification))
    @hours = User::EMAIL_VERIFICATION_VALID_FOR.in_hours.to_i
    mail subject: "Verify your email address", to: user.email_address
  end

  # To one System Admin, when a pending user has verified their email and can be approved.
  def new_sign_up(admin:, user:)
    @admin = admin
    @user  = user
    @url   = system_admin_user_url(user)
    mail subject: "A sign-up is waiting for approval", to: admin.email_address
  end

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
