# app/helpers/footer_helper.rb
module FooterHelper
  UNKNOWN = "unknown".freeze

  ENVIRONMENT_LABELS = {
    "development" => "DEV",
    "test" => "TEST"
  }.freeze

  def footer_version
    version = build_info_service.version
    version ? "v#{version}" : UNKNOWN
  end

  def footer_deploy_date
    build_date = build_info_service.build_date
    return UNKNOWN if build_date.blank?

    Date.parse(build_date).strftime("%-d-%b-%Y")
  rescue ArgumentError, TypeError
    UNKNOWN
  end

  def footer_git_sha
    build_info_service.git_sha || UNKNOWN
  end

  def footer_environment_label
    ENVIRONMENT_LABELS[Rails.env]
  end

  def show_footer_environment_row?
    !Rails.env.production?
  end

  # "Report A Snag" in the footer (Snag Block 5): for signed-in users who may report, on every page but
  # the report form itself. It passes the page's path; SnagsController#new works out the app from it.
  def show_snag_report_link?
    user = Current.user
    return false unless user
    return false if controller_name == "snags" && %w[new create].include?(action_name)

    Policy.new(user, :snag).can_create?
  end

  def snag_report_link_path = new_snag_snag_path(from: request.path)

  def footer_class
    @show_left_nav ? "site-footer site-footer--indented" : "site-footer"
  end

  private

  def build_info_service
    @build_info_service ||= BuildInfoService.new
  end
end
