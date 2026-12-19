# app/controllers/snags_controller.rb
#
# Snag Block 1: report a snag and see it. Any signed-in user may report (Policy, :snag); a user
# only ever finds their own snags (another user's number is a 404), admins find any. The
# Reporter, Status, Priority and Source are never taken from the form.
class SnagsController < ApplicationController
  include Navigable

  before_action :require_snag_create!, only: %i[new create]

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
    @snag = snags_for_current_user.find(params[:id])
    @admin_view = current_user.can_administer?
  end

  private

  def require_snag_create!
    return if Policy.new(current_user, :snag).can_create?

    redirect_to snag_path, alert: "Not authorised."
  end

  def snags_for_current_user
    current_user.can_administer? ? Snag.all : current_user.snags
  end

  def snag_params
    params.expect(snag: %i[summary description app kind])
  end
end
