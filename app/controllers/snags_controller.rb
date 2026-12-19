# app/controllers/snags_controller.rb
#
# Snag Blocks 1 and 2: report a snag, see it, list your own (My Snags) and edit it. Any signed-in
# user may report (Policy, :snag); a user only ever finds their own snags (another user's number
# is a 404), admins find any. The reporter may edit only while the snag is New, admins any time
# (Policy#can_update?). The Reporter, Status, Priority and Source are never taken from the form.
class SnagsController < ApplicationController
  include Navigable

  before_action :require_snag_create!, only: %i[new create]
  before_action :set_snag, only: %i[show edit update]
  before_action :require_snag_update!, only: %i[edit update]

  def mine
    @snags = current_user.snags.newest_first
  end

  def new
    @snag = Snag.new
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

  def require_snag_create!
    return if Policy.new(current_user, :snag).can_create?

    redirect_to snag_path, alert: "Not authorised."
  end

  def require_snag_update!
    return if Policy.new(current_user, @snag).can_update?

    redirect_to snag_snag_path(@snag), alert: "Not authorised."
  end

  def set_snag
    @snag = snags_for_current_user.find(params[:id])
  end

  def snags_for_current_user
    current_user.can_administer? ? Snag.all : current_user.snags
  end

  def snag_params
    params.expect(snag: %i[summary description app kind])
  end
end
