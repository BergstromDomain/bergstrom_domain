module Authentication
  extend ActiveSupport::Concern

  included do
    before_action :require_authentication
    helper_method :authenticated?
    helper_method :current_user
  end

  class_methods do
    def allow_unauthenticated_access(**options)
      skip_before_action :require_authentication, **options
    end
  end

  private

  def authenticated?
    resume_session
  end

  def current_user
    Current.session&.user
  end

  def require_authentication
    resume_session || request_authentication
  end

  def resume_session
    Current.session ||= find_session_by_cookie
  end

  # A session only works while its user is active: one belonging to a pending or suspended user
  # is deleted. The reason shows on this page if it renders (a public page), and
  # request_authentication carries it to the sign-in page if it redirects.
  def find_session_by_cookie
    found = Session.find_by(id: cookies.signed[:session_id]) if cookies.signed[:session_id]
    return found if found.nil? || found.user.active?

    @inactive_session_message = inactive_user_message(found.user)
    flash.now[:alert] = @inactive_session_message
    found.destroy!
    cookies.delete(:session_id)
    nil
  end

  def request_authentication
    session[:return_to_after_authenticating] = request.url
    flash[:alert] = @inactive_session_message if @inactive_session_message
    redirect_to new_session_path
  end

  # Why a user who isn't active can't sign in. Shown only after the right password.
  def inactive_user_message(user)
    if user.suspended?
      "Your account is suspended."
    elsif !user.email_verified?
      "Please verify your email address first. Use Resend verification email below if you need a new link."
    else
      "Your sign up request is waiting for a system admin's approval."
    end
  end

  def after_authentication_url
    session.delete(:return_to_after_authenticating) || preferred_start_page_url || root_url
  end

  def preferred_start_page_url
    return unless current_user

    case current_user.start_page
    when "event_tracker" then occasions_start_page_url(current_user)
    when "blog_posts"    then chronicle_start_page_url(current_user)
    when "recipes"       then cookbook_start_page_url(current_user)
    end
  end

  def chronicle_start_page_url(user)
    case user.app_settings_for("blog_posts").start_page
    when "browse_posts"          then blog_posts_url
    when "filter_posts"          then filter_blog_posts_url
    when "my_published_posts"    then filter_blog_posts_url(author_id: user.id, published: "published")
    when "my_unpublished_posts"  then filter_blog_posts_url(author_id: user.id, published: "draft")
    when "blog_categories"       then blog_categories_url
    else                              chronicle_url
    end
  end

  # Choices are added as each Cookbook page is built.
  def cookbook_start_page_url(user)
    case user.app_settings_for("recipes").start_page
    when "browse_by_cuisine"   then browse_by_cuisine_recipes_url
    when "browse_by_food_type" then browse_by_food_type_recipes_url
    when "filter_recipes"      then filter_recipes_url
    when "find_by_ingredients" then find_by_ingredients_recipes_url
    when "cuisines"   then cuisines_url
    when "food_types" then food_types_url
    when "languages"  then languages_url
    else                   cookbook_url
    end
  end

  def occasions_start_page_url(user)
    case user.app_settings_for("event_tracker").start_page
    when "events_by_day"   then events_by_day_url
    when "events_by_week"  then events_by_week_url
    when "events_by_month" then events_by_month_url
    when "people"          then people_url
    when "event_types"     then event_types_url
    else                        event_tracker_url
    end
  end

  def start_new_session_for(user)
    user.sessions.create!(user_agent: request.user_agent, ip_address: request.remote_ip).tap do |session|
      Current.session = session
      cookies.signed.permanent[:session_id] = { value: session.id, httponly: true, same_site: :lax }
    end
  end

  def terminate_session
    Current.session.destroy
    cookies.delete(:session_id)
  end
end
