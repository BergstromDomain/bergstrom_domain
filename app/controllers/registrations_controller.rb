# app/controllers/registrations_controller.rb
class RegistrationsController < ApplicationController
  allow_unauthenticated_access
  # Sign Up is for people without an account: a signed-in user would make a second, pending one.
  # Before the rate limit, so they're told why rather than "too many sign-ups".
  before_action :send_signed_in_users_home
  rate_limit to: 5, within: 1.hour, only: :create, with: -> { redirect_to sign_up_path, alert: "Too many sign-ups from this network. Try again in an hour." }

  def new
    @user = User.new
  end

  def create
    @user = User.new(registration_params)
    @user.status = :pending

    if params.dig(:user, :profile_image).blank?
      @user.errors.add(:profile_image, "must be attached")
      render :new, status: :unprocessable_entity and return
    end

    if @user.save
      @user.profile_image.attach(params[:user][:profile_image])
      UserMailer.verify_email(@user).deliver_later
      redirect_to root_path,
                  notice: "Your sign up request has been submitted. Check your inbox to verify your email address."
    else
      render :new, status: :unprocessable_entity
    end
  end

  private

  def send_signed_in_users_home
    redirect_to root_path, notice: "You're already signed in." if authenticated?
  end

  def registration_params
    params.expect(user: [
      :first_name,
      :last_name,
      :email_address,
      :password,
      :password_confirmation,
      :message_to_admin
    ])
  end
end
