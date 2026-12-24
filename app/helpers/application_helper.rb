# app/helpers/application_helper.rb
module ApplicationHelper
  # Returns true for Content Creator and above — controls Actions and
  # Import & Export section visibility in the left nav.
  def can_see_left_nav_actions?
    current_user&.content_creator? || current_user&.admin? || current_user&.system_admin?
  end

  # Returns the correct CSS class string for a left nav link,
  # applying the active modifier when ctrl matches the current controller.
  # A left nav link's class and aria-current: active on the exact page it goes to, not the whole
  # controller, so Cookbook's Browse, Filter and Find By Ingredients pages each light up their own link
  # (Snag #7; Nik's choice 2026-12-24: the exact page, not the section). A link with parameters (My
  # Published Recipes) also needs the page's parameters to match. A plain link to a page that such
  # links share (Filter Recipes) gives way to them: pass them as yields_to.
  def left_nav_link_attrs(path, yields_to: [])
    active = left_nav_page?(path) && yields_to.none? { |other| left_nav_page?(other) }
    { class: active ? "left-nav-link left-nav-link--active" : "left-nav-link", aria: active ? { current: "page" } : {} }
  end

  # The request is on this path; when the path has a query, with the same parameters (ignoring blank
  # ones, their order and the page number).
  def left_nav_page?(path)
    link_path, query = path.split("?", 2)
    return false unless request.path == link_path
    return true if query.nil?

    left_nav_params(Rack::Utils.parse_query(query)) == left_nav_params(request.query_parameters)
  end

  def left_nav_params(params)
    params.to_h.transform_keys(&:to_s).except("page").reject { |_key, value| value.blank? }
  end

  # Icon (and color) representing a Classifiable record's classification —
  # used anywhere a record's visibility level needs a compact visual marker.
  # Colors mirror the icon-button--success/--primary/--danger scheme used
  # for Contacts Management's action icons: green for the most open
  # classification, red for the most locked-down, blue in between.
  CLASSIFICATION_ICONS = {
    "unrestricted" => "globe",
    "contacts"     => "users",
    "restricted"   => "lock"
  }.freeze

  CLASSIFICATION_ICON_CLASSES = {
    "unrestricted" => "classification-icon--success",
    "contacts"     => "classification-icon--primary",
    "restricted"   => "classification-icon--danger"
  }.freeze

  def classification_icon(classification)
    CLASSIFICATION_ICONS.fetch(classification, "help-circle")
  end

  def classification_icon_class(classification)
    CLASSIFICATION_ICON_CLASSES.fetch(classification, "")
  end
end
