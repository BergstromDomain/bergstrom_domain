# app/controllers/email_verifications_controller.rb
# The page the link in the verification email opens. Public: the link itself is the proof, and a
# pending user can't sign in yet. A bad, expired or out-of-date link verifies nobody.
class EmailVerificationsController < ApplicationController
  allow_unauthenticated_access

  def show
    @user = User.find_by_token_for(:email_verification, params[:token])
    return render(:invalid, status: :not_found) unless @user

    @already_verified = @user.email_verified?
    @user.verify_email!
  end
end
