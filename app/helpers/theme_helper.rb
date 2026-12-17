# app/helpers/theme_helper.rb
#
# The page's theme, written on <body data-theme="…">: "professional" (dark)
# for Professional apps, "personal" (light) for everything else, including the
# pages outside any app. Navigable sets @left_nav_section for every app page.
module ThemeHelper
  PROFESSIONAL_SECTIONS = AppCatalog.professional.map(&:key).freeze

  def app_theme
    PROFESSIONAL_SECTIONS.include?(@left_nav_section) ? "professional" : "personal"
  end
end
