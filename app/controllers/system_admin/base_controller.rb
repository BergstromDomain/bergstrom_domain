# app/controllers/system_admin/base_controller.rb
module SystemAdmin
  class BaseController < ApplicationController
    before_action :require_system_admin!

    private

    def require_system_admin!
      unless authenticated? && current_user.system_admin?
        # main_app: Mission Control's controllers inherit this check, and inside the engine root_path is
        # the engine's own root, which would redirect back here for ever.
        redirect_to main_app.root_path, alert: "You are not authorised to access that page."
      end
    end
  end
end
