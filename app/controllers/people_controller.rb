# app/controllers/people_controller.rb
class PeopleController < ApplicationController
  include Navigable
  include OccasionsVisibility

  allow_unauthenticated_access only: %i[index show]
  before_action :resume_session_if_available, only: %i[index show]
  before_action :set_person,  only: %i[show edit update destroy mute unmute]
  before_action :set_policy,  only: %i[index new create edit update destroy]

  def index
    @selected_letter = params[:letter].presence&.upcase

    visible = visible_people_scope.includes(image_attachment: :blob)

    if authenticated?
      @selected_classifications = selected_classifications
      visible = visible.where(classification: @selected_classifications)
    end

    # available_letters runs its own raw SQL against this scope — computed
    # before adding the :user include below, since eager-loading a second
    # table that also has first_name/last_name columns makes that raw SQL's
    # bare column references ambiguous.
    @available_letters = Person.available_letters(visible)

    scoped = @selected_letter.present? ? visible.by_letter(@selected_letter) : visible

    @people = scoped.order(:last_name, :first_name)
                     .includes(events: :event_type, user: { profile_image_attachment: :blob })

    @muted_person_ids = authenticated? ? current_user.person_mutes.pluck(:person_id).to_set : Set.new
  end

  def show
    @policy = Policy.new(current_user, @person)
    unless @policy.can_read?
      redirect_to people_path, alert: "You do not have permission to view that person."
    end
  end

  def new
    unless @policy.can_create?
      redirect_to people_path, alert: "You do not have permission to create people."
      return
    end

    default_classification = current_user.app_settings_for("event_tracker").default_classification
    @person = Person.new(classification: default_classification)
  end

  def create
    unless @policy.can_create?
      redirect_to people_path, alert: "You do not have permission to create people."
      return
    end

    @person = Person.new(person_params)
    @person.user = current_user
    if @person.save
      toast_created(@person)
      redirect_to @person
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    unless @policy.can_update?
      redirect_to @person, alert: "You do not have permission to modify that person."
    end
  end

  def update
    unless @policy.can_update?
      redirect_to @person, alert: "You do not have permission to modify that person."
      return
    end

    previous_label = @person.to_toast_label
    @person.updater = current_user
    # An existing account whose platform changes has the new platform read when it's validated: load
    # them with the accounts in one query, not one per account. Nothing else reads them (the form sends
    # every account's platform id, changed or not, and only needs the ids).
    preload_social_media_platforms if social_media_platforms_change?
    if @person.update(person_params)
      toast_updated(@person, previous_label: previous_label)
      redirect_to @person
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    unless @policy.can_delete?
      redirect_to @person, alert: "You do not have permission to delete that person."
      return
    end

    if @person.destroy
      toast_deleted(@person)
      redirect_to people_path
    else
      redirect_to @person, alert: @person.errors.full_messages.to_sentence
    end
  end

  # Mute and unmute name the person, so they need the same read check as show (Snag #154).
  def mute
    return refuse_unreadable_person unless Policy.new(current_user, @person).can_read?

    current_user.person_mutes.find_or_create_by!(person: @person)
    redirect_to people_path, notice: "#{@person.full_name} muted."
  end

  def unmute
    return refuse_unreadable_person unless Policy.new(current_user, @person).can_read?

    mute = current_user.person_mutes.find_by(person: @person)
    return redirect_to people_path, notice: "#{@person.full_name} wasn't muted." if mute.nil?

    mute.destroy!
    redirect_to people_path, notice: "#{@person.full_name} unmuted."
  end

  private

  def selected_classifications
    if params[:classifications]
      Array(params[:classifications]) & Person.classifications.keys
    else
      current_user.default_classifications
    end
  end

  def social_media_platforms_change?
    submitted = person_params[:person_social_media_accounts_attributes]
    return false if submitted.blank?

    current = @person.person_social_media_accounts.to_h { |account| [ account.id.to_s, account.social_media_platform_id.to_s ] }
    submitted.values.any? do |account|
      account.key?(:social_media_platform_id) && current.key?(account[:id].to_s) &&
        current[account[:id].to_s] != account[:social_media_platform_id].to_s
    end
  end

  def preload_social_media_platforms
    ActiveRecord::Associations::Preloader.new(records: [ @person ],
                                              associations: { person_social_media_accounts: :social_media_platform }).call
  end

  def refuse_unreadable_person
    redirect_to people_path, alert: "You do not have permission to view that person."
  end

  def set_person
    @person = Person.includes(image_attachment: :blob).friendly.find(params[:id])
  rescue ActiveRecord::RecordNotFound
    render file: "#{Rails.root}/public/404.html", status: :not_found
  end

  def set_policy
    resource = defined?(@person) && @person ? @person : :event_tracker
    @policy  = Policy.new(current_user, resource)
  end

  def resume_session_if_available
    resume_session
  end

  def person_params
    params.require(:person).permit(
      :first_name,
      :middle_name,
      :last_name,
      :description,
      :work_email,
      :classification,
      :image,
      person_social_media_accounts_attributes: %i[id social_media_platform_id username _destroy]
    )
  end
end
