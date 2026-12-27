# app/controllers/events_controller.rb
class EventsController < ApplicationController
  include Navigable
  include OccasionsVisibility

  allow_unauthenticated_access only: %i[index show by_day by_week by_month]
  before_action :resume_session_if_available, only: %i[index show by_day by_week by_month]
  before_action :set_event,    only: %i[show edit update destroy mute unmute]
  before_action :set_policy,   only: %i[new create edit update destroy]

  def index
    @selected_month   = params[:month]&.to_i
    @selected_type_id = params[:event_type_id]&.to_i
    @show_all         = params[:show_all] == "true"

    base = visible_events_scope.includes(:event_type, image_attachment: :blob,
                                         people: { image_attachment: :blob })

    base = base.where(month: @selected_month) if @selected_month&.between?(1, 12)
    base = base.where(event_type_id: @selected_type_id) if @selected_type_id.present?

    if authenticated?
      @selected_classifications = selected_classifications
      base = base.where(classification: @selected_classifications)
    end

    base = base.merge(Event.not_muted_for(current_user)) if authenticated? && !@show_all

    @events = if @selected_month
      base.order(:day, :title)
    else
      base.order(:month, :day, :title)
    end

    @muted_event_ids = authenticated? ? current_user.event_mutes.pluck(:event_id).to_set : Set.new
  end

  def by_day
    @date         = parse_date_param(params[:date], Date.current)
    @events       = events_on_date(@date)
    @previous_day = @date - 1.day
    @next_day     = @date + 1.day
  end

  def by_week
    anchor         = parse_date_param(params[:date], Date.current)
    @week_start    = anchor.beginning_of_week
    @week_end      = anchor.end_of_week
    @events        = events_in_week(@week_start, @week_end)
    @previous_week = @week_start - 1.day
    @next_week     = @week_end + 1.day
  end

  def by_month
    @selected_month = Integer(params[:month], exception: false)
    @selected_month = Date.current.month unless @selected_month&.between?(1, 12)

    scope = visible_events_scope.where(month: @selected_month)
    scope = scope.merge(Event.not_muted_for(current_user)) if authenticated?

    @events = scope.includes(:event_type, image_attachment: :blob,
                              people: { image_attachment: :blob })
               .order(:year, :day, "LOWER(title)")
  end

  def show
    @policy = Policy.new(current_user, @event)
    unless @policy.can_read?
      redirect_to events_path, alert: "You do not have permission to view that event."
    end
  end

  def new
    unless @policy.can_create?
      redirect_to events_path, alert: "You do not have permission to create events."
      return
    end

    default_classification = current_user.app_settings_for("event_tracker").default_classification
    @event = Event.new(classification: default_classification)
  end

  def create
    unless @policy.can_create?
      redirect_to events_path, alert: "You do not have permission to create events."
      return
    end

    @event = Event.new(event_params)
    @event.user = current_user
    if @event.save
      toast_created(@event)
      redirect_to @event
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    unless @policy.can_update?
      redirect_to @event, alert: "You do not have permission to modify that event."
    end
  end

  def update
    unless @policy.can_update?
      redirect_to @event, alert: "You do not have permission to modify that event."
      return
    end

    previous_label = @event.to_toast_label
    @event.updater = current_user
    if @event.update(event_params)
      toast_updated(@event, previous_label: previous_label)
      redirect_to @event
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    unless @policy.can_delete?
      redirect_to @event, alert: "You do not have permission to delete that event."
      return
    end

    @event.destroy
    toast_deleted(@event)
    redirect_to events_path
  end

  # Mute and unmute name the event, so they need the same read check as show (as Snag #154 for people).
  def mute
    return refuse_unreadable_event unless Policy.new(current_user, @event).can_read?

    current_user.event_mutes.find_or_create_by!(event: @event)
    redirect_to events_path, notice: "#{@event.title} muted."
  end

  def unmute
    return refuse_unreadable_event unless Policy.new(current_user, @event).can_read?

    mute = current_user.event_mutes.find_by(event: @event)
    return redirect_to events_path, notice: "#{@event.title} wasn't muted." if mute.nil?

    mute.destroy!
    redirect_to events_path, notice: "#{@event.title} unmuted."
  end

  private

  def refuse_unreadable_event
    redirect_to events_path, alert: "You do not have permission to view that event."
  end

  # The People list on Create An Event: the people the viewer may see, plus any already on the event (Snag #85).
  def people_choices_for(event)
    Person.where(id: visible_person_ids.to_a + event.person_ids).order(:last_name, :first_name)
  end
  helper_method :people_choices_for

  # Create and update keep only people the viewer may see, or who are already on the event, so a hand-made
  # request can't link someone else's Restricted person (Snag #85).
  def allowed_person_ids(ids)
    allowed = visible_person_ids | (@event&.persisted? ? @event.person_ids.to_set : Set.new)
    Array(ids).compact_blank.map(&:to_i).select { |id| allowed.include?(id) }
  end

  def selected_classifications
    if params[:classifications]
      Array(params[:classifications]) & Event.classifications.keys
    else
      current_user.default_classifications
    end
  end

  def events_on_date(date)
    scope = visible_events_scope.where(month: date.month, day: date.day)
    scope = scope.merge(Event.not_muted_for(current_user)) if authenticated?

    scope
      .includes(:event_type, image_attachment: :blob,
                people: { image_attachment: :blob })
      .order("LOWER(title)")
  end

  def events_in_week(start_date, end_date)
    day_pairs = (start_date..end_date).map { |d| [ d.month, d.day ] }

    scope = day_pairs
      .map { |month, day| visible_events_scope.where(month: month, day: day) }
      .reduce { |combined, condition| combined.or(condition) }
    scope = scope.merge(Event.not_muted_for(current_user)) if authenticated?

    scope
      .includes(:event_type, image_attachment: :blob,
                people: { image_attachment: :blob })
      .order(:year, :month, :day, "LOWER(title)")
  end

  def parse_date_param(raw, fallback)
    Date.parse(raw.to_s)
  rescue ArgumentError, TypeError
    fallback
  end

  def set_event
    @event = Event.includes(:event_type, image_attachment: :blob)
                  .friendly.find(params[:id])
  rescue ActiveRecord::RecordNotFound
    render file: "#{Rails.root}/public/404.html", status: :not_found
  end

  def set_policy
    resource = @event || :event_tracker
    @policy  = Policy.new(current_user, resource)
  end

  def resume_session_if_available
    resume_session
  end

  def event_params
    permitted = params.require(:event).permit(
      :event_type_id, :title, :description, :day, :month, :year,
      :image, :classification, person_ids: []
    )
    permitted[:person_ids] = allowed_person_ids(permitted[:person_ids]) if permitted.key?(:person_ids)
    permitted
  end
end
