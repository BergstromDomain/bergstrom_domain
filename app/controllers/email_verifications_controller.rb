# app/controllers/email_verifications_controller.rb
# The page the link in the verification email opens, and the page that sends a new link. Public: the
# link itself is the proof, and a pending user can't sign in yet. A bad, expired or out-of-date link
# verifies nobody; the resend answer never says whether an account exists.
class EmailVerificationsController < ApplicationController
  allow_unauthenticated_access
  rate_limit to: 3, within: 15.minutes, only: :create,
             with: -> { redirect_to new_email_verification_path, alert: "Too many requests. Try again in 15 minutes." }

  def new
  end

  # Sends only to an existing address that isn't verified yet, whatever the account's status.
  def create
    address = params[:email_address].to_s.strip.downcase
    user = User.find_by(email_address: address) if address.present?
    UserMailer.verify_email(user).deliver_later if user && !user.email_verified?

    redirect_to new_session_path,
                notice: "If an account with that address is waiting for verification, we've sent a new link."
  end

  def show
    @user = User.find_by_token_for(:email_verification, params[:token])
    return render(:invalid, status: :not_found) unless @user

    @already_verified = @user.email_verified?
    @user.verify_email!
    notify_system_admins unless @already_verified
  end

  private

  # A pending request can be approved once the email is verified, so every active System Admin is told then.
  def notify_system_admins
    return unless @user.pending?

    admins = User.system_admin.active
    if admins.none?
      Rails.logger.warn("new_sign_up: no active System Admin to tell about user #{@user.id}")
      return
    end

    admins.find_each { |admin| UserMailer.new_sign_up(admin: admin, user: @user).deliver_later }
  end
end
