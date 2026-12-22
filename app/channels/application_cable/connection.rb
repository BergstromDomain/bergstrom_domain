module ApplicationCable
  class Connection < ActionCable::Connection::Base
    identified_by :current_user

    def connect
      set_current_user || reject_unauthorized_connection
    end

    private
      def set_current_user
        # Only an active user's session connects, as for the web pages (Authentication).
        session = Session.find_by(id: cookies.signed[:session_id])
        self.current_user = session.user if session&.user&.active?
      end
  end
end
