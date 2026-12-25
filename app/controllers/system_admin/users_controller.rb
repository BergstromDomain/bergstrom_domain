# app/controllers/system_admin/users_controller.rb
module SystemAdmin
  class UsersController < BaseController
    def index
      @users = if params[:status].present?
                 User.where(status: params[:status]).order("LOWER(last_name), LOWER(first_name)")
      else
                 User.all.order("LOWER(last_name), LOWER(first_name)")
      end
    end

    def show
      @user = User.find(params[:id])
    end

    # Only a user who has verified their email can be approved; the page shows Approve disabled until then.
    def approve
      @user = User.find(params[:id])
      unless @user.pending?
        redirect_to system_admin_user_path(@user), alert: "Only a pending sign-up request can be approved." and return
      end
      unless @user.email_verified?
        redirect_to system_admin_user_path(@user),
          alert: "#{@user.first_name} #{@user.last_name}'s email address isn't verified yet, so the request can't be approved." and return
      end

      @user.update!(status: :active)
      UserMailer.approved(@user).deliver_later
      redirect_to system_admin_user_path(@user), notice: "#{@user.first_name} #{@user.last_name} has been approved."
    end

    # A user who has reported snags can't be removed (snags are never deleted): the admin is told
    # to suspend them instead. The email goes only once the user is really gone.
    def reject
      @user = User.find(params[:id])
      unless @user.pending?
        redirect_to system_admin_user_path(@user), alert: "Only a pending sign-up request can be rejected." and return
      end
      unless @user.destroy
        redirect_to system_admin_user_path(@user),
          alert: "#{@user.first_name} #{@user.last_name} has reported snags, so they can't be removed. Suspend them instead." and return
      end

      UserMailer.rejected(email_address: @user.email_address, first_name: @user.first_name).deliver_later
      redirect_to system_admin_users_path, notice: "Registration rejected and user removed."
    end

    # Not yourself: a System Admin suspends their own account in Settings, and here it could leave the
    # site with no System Admin to reactivate anyone.
    def suspend
      @user = User.find(params[:id])
      if @user == current_user
        redirect_to system_admin_user_path(@user),
          alert: "You can't suspend yourself here. To suspend your own account, use Settings." and return
      end

      User.transaction do
        @user.update!(status: :suspended)
        @user.sessions.destroy_all
      end
      UserMailer.suspended(@user).deliver_later
      redirect_to system_admin_user_path(@user), notice: "#{@user.first_name} #{@user.last_name} has been suspended."
    end

    # Only for suspended accounts: a pending one comes in through Approve, which needs a verified email.
    def reactivate
      @user = User.find(params[:id])
      unless @user.suspended?
        redirect_to system_admin_user_path(@user), alert: "Only a suspended account can be reactivated." and return
      end

      @user.update!(status: :active)
      redirect_to system_admin_user_path(@user), notice: "#{@user.first_name} #{@user.last_name} has been reactivated."
    end

    # Not your own: another System Admin changes it, so the site always keeps one.
    def role
      @user = User.find(params[:id])
      if @user == current_user
        redirect_to system_admin_user_path(@user), alert: "You can't change your own role. Another System Admin can." and return
      end
      unless User.roles.key?(params[:role].to_s)
        redirect_to system_admin_user_path(@user), alert: "Choose one of the roles in the list." and return
      end

      @user.update!(role: params[:role])
      redirect_to system_admin_user_path(@user), notice: "Role updated."
    end
  end
end
