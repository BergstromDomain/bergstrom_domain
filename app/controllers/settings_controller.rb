class SettingsController < ApplicationController
  include Navigable

  before_action :require_authentication
  rate_limit to: 3, within: 15.minutes, only: :resend_verification,
             with: -> { redirect_to settings_path, alert: "Too many requests. Try again in 15 minutes." }

  def show
  end

  def edit
    @user = Current.user
  end

  def update
    @user = Current.user
    @user.assign_attributes(settings_params)
    # A new address isn't verified: clear the flag in the same save, so it can't stay set on its own.
    @user.email_verified_at = nil if @user.email_address_changed?

    if @user.save
      if @user.saved_change_to_email_address?
        UserMailer.verify_email(@user).deliver_later
        redirect_to settings_path,
                    notice: "Your details have been updated. Check your inbox to verify your new email address."
      else
        redirect_to settings_path, notice: "Your details have been updated."
      end
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def update_password
    if Current.user.authenticate(params[:current_password])
      # has_secure_password ignores a blank password, so update would succeed without changing it.
      if params[:password].blank?
        @password_errors = ActiveModel::Errors.new(Current.user).tap { |e| e.add(:password, :blank) }
        render :show, status: :unprocessable_entity
      elsif Current.user.update(
           password: params[:password],
           password_confirmation: params[:password_confirmation]
         )
        redirect_to settings_path, notice: "Password updated."
      else
        @password_errors = Current.user.errors
        render :show, status: :unprocessable_entity
      end
    else
      @password_errors = ActiveModel::Errors.new(Current.user).tap do |e|
        e.add(:base, "Current password is incorrect")
      end
      render :show, status: :unprocessable_entity
    end
  end

  def destroy
    Current.user.update_column(:status, "suspended")
    Current.user.sessions.where.not(id: Current.session.id).destroy_all
    terminate_session
    redirect_to root_path, notice: "Your account has been suspended."
  end

  def resend_verification
    if Current.user.email_verified?
      redirect_to settings_path, notice: "Your email address is already verified."
    else
      UserMailer.verify_email(Current.user).deliver_later
      redirect_to settings_path, notice: "Verification email sent to #{Current.user.email_address}."
    end
  end

  def preferences
    @user = Current.user
  end

  def update_preferences
    @user = Current.user

    if @user.update(preferences_params)
      redirect_to preferences_settings_path, notice: "Preferences updated."
    else
      render :preferences, status: :unprocessable_entity
    end
  end

  def chronicle_settings
    @user_app_setting = Current.user.app_settings_for("blog_posts")
  end

  def update_chronicle_settings
    @user_app_setting = Current.user.app_settings_for("blog_posts")

    if @user_app_setting.update(app_setting_params)
      redirect_to chronicle_settings_path, notice: "Chronicle Settings updated."
    else
      render :chronicle_settings, status: :unprocessable_entity
    end
  end

  def cookbook_settings
    @user_app_setting = Current.user.app_settings_for("recipes")
  end

  def update_cookbook_settings
    @user_app_setting = Current.user.app_settings_for("recipes")

    if @user_app_setting.update(cookbook_setting_params)
      redirect_to cookbook_settings_path, notice: "Cookbook Settings updated."
    else
      render :cookbook_settings, status: :unprocessable_entity
    end
  end

  def occasions_settings
    @user_app_setting = Current.user.app_settings_for("event_tracker")
  end

  def update_occasions_settings
    @user_app_setting = Current.user.app_settings_for("event_tracker")

    if @user_app_setting.update(app_setting_params)
      redirect_to occasions_settings_path, notice: "Occasions Settings updated."
    else
      render :occasions_settings, status: :unprocessable_entity
    end
  end

  private

  def settings_params
    params.require(:user).permit(:first_name, :last_name, :email_address, :profile_image)
  end

  def preferences_params
    attrs = params.require(:user).permit(:start_page, default_classifications: [])
    attrs[:default_classifications] = attrs[:default_classifications].reject(&:blank?) if attrs.key?(:default_classifications)
    attrs
  end

  def app_setting_params
    attrs = params.require(:user_app_setting).permit(:start_page, :default_classification)
    attrs[:start_page] = attrs[:start_page].presence if attrs.key?(:start_page)
    attrs
  end

  def cookbook_setting_params
    app_setting_params.merge(params.require(:user_app_setting).permit(:default_language_id))
  end
end
