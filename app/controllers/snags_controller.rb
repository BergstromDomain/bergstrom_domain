# app/controllers/snags_controller.rb
#
# Snag Blocks 1-3: report a snag, see it, list your own (My Snags), edit it, and for admins list
# every snag (All Snags) and set Status, Priority and Fixed In. Any signed-in user may report
# (Policy, :snag); a user only ever finds their own snags (another user's number is a 404), admins
# find any. The reporter may edit only while the snag is New, admins any time (Policy#can_update?).
# The Reporter, the date and the Source are never taken from the form; Status, Priority and Fixed In
# only from an admin; the Page (Block 5) only when the snag is reported.
class SnagsController < ApplicationController
  include Navigable
  include Pagy::Method

  before_action :require_admin!, only: :index
  before_action :require_snag_create!, only: %i[new create]
  before_action :set_snag, only: %i[show edit update]
  before_action :require_snag_update!, only: %i[edit update]

  def index
    @filters = params.permit(:status, :app, :kind, :priority, :user_id).to_h.symbolize_keys
    @sort = Snag::SORT_COLUMNS.include?(params[:sort]) ? params[:sort] : "reported"
    @direction = params[:direction] == "asc" ? "asc" : "desc"
    @pagy, @snags = pagy(:offset, Snag.filtered(**@filters).sorted_by(@sort, @direction).includes(:user),
                         limit: Snag::PER_PAGE)
    return redirect_to_last_page(snag_snags_path) unless @pagy.in_range?

    @filtered = @filters.values.any?(&:present?)
    @any_snags = Snag.exists?
    @reporter_options = User.where(id: Snag.select(:user_id)).order(Arel.sql("LOWER(last_name), LOWER(first_name)"))
  end

  def mine
    @pagy, @snags = pagy(:offset, current_user.snags.newest_first, limit: Snag::PER_PAGE)
    redirect_to_last_page(mine_snag_snags_path) unless @pagy.in_range?
  end

  # From the footer's "Report A Snag" (Block 5), `from` is the page the user was on: the snag keeps it,
  # and its app is chosen for them (they can change it).
  def new
    # local_path here, not only the model's normalizer: a form field shows the value as it was given
    # (before normalizing), so an outside URL in `from` would otherwise reach the hidden field.
    page_url = Snag.local_path(params[:from])
    @snag = Snag.new(page_url: page_url)
    @snag.app = Snag.app_for_path(page_url) if page_url
  end

  def create
    @snag = current_user.snags.new(snag_params)
    if @snag.save
      toast_reported(@snag)
      redirect_to snag_snag_path(@snag)
    else
      render :new, status: :unprocessable_entity
    end
  end

  def show
    @admin_view = current_user.can_administer?
    @can_edit = Policy.new(current_user, @snag).can_update?
  end

  def edit
  end

  def update
    previous_label = @snag.to_toast_label
    if @snag.update(snag_params)
      toast_updated(@snag, previous_label: previous_label)
      redirect_to snag_snag_path(@snag)
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  # A page past the last one (an old link after snags were closed) goes to the last page that exists,
  # keeping the filters and sort. Pagy already treats a page that isn't a positive number as page 1.
  def redirect_to_last_page(path)
    redirect_to "#{path}?#{request.query_parameters.merge("page" => @pagy.last).to_query}"
  end

  def require_admin!
    redirect_to mine_snag_snags_path, alert: "Not authorised." unless current_user.can_administer?
  end

  def require_snag_create!
    return if Policy.new(current_user, :snag).can_create?

    redirect_to snag_path, alert: "Not authorised."
  end

  # Someone else's snag is already a 404 (set_snag), so the only person refused here is the reporter whose
  # snag has left New: tell them why (Snag #96).
  def require_snag_update!
    return if Policy.new(current_user, @snag).can_update?

    redirect_to snag_snag_path(@snag), alert: "You can change a snag only while it's New."
  end

  def set_snag
    @snag = snags_for_current_user.find(params[:id])
  end

  def snags_for_current_user
    current_user.can_administer? ? Snag.all : current_user.snags
  end

  def snag_params
    fields = %i[summary description app kind]
    # The page is the system's, set once from the footer link; never changed by an edit.
    fields += %i[page_url] if action_name == "create"
    # A new snag always starts New and Medium (Block 1), even an admin's: the admin fields are for edits.
    fields += %i[status priority fixed_in] if action_name == "update" && current_user.can_administer?
    params.expect(snag: fields)
  end
end
