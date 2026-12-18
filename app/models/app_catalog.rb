# app/models/app_catalog.rb
#
# The site's built apps, each with its category (Personal or Professional) and
# its tag line. The top nav builds its two app menus from it, and each app's
# landing page shows the tag line as its subtitle, so the two always match.
#
# Changed by a commit, not in the app. `key` is the app's AppPermission
# app_name; `path_helper` names its landing page route.
module AppCatalog
  CATEGORIES = %i[personal professional].freeze

  App = Data.define(:key, :brand, :path_helper, :category, :tagline) do
    def initialize(key:, brand:, path_helper:, category:, tagline:)
      key = key.to_sym
      category = category.to_sym
      unless AppPermission.app_names.key?(key.to_s)
        raise ArgumentError, "#{key} is not an AppPermission app name"
      end
      raise ArgumentError, "unknown category #{category} for #{brand}" unless CATEGORIES.include?(category)
      raise ArgumentError, "#{brand} needs a tag line" if tagline.blank?

      super
    end
  end

  APPS = [
    App.new(key: :blog_posts, brand: "Chronicle", path_helper: :chronicle_path, category: :personal,
            tagline: "Write, publish, and share blog posts."),
    App.new(key: :recipes, brand: "Cookbook", path_helper: :cookbook_path, category: :personal,
            tagline: "Collect, cook, and share your favourite recipes."),
    App.new(key: :docket, brand: "Docket", path_helper: :docket_path, category: :personal,
            tagline: "Make to-do lists, share them, and see what's due."),
    App.new(key: :dossier, brand: "Dossier", path_helper: :dossier_path, category: :professional,
            tagline: "Your whole career in one place, ready for any CV."),
    App.new(key: :event_tracker, brand: "Occasions", path_helper: :event_tracker_path, category: :personal,
            tagline: "Track people, events, and the connections between them."),
    App.new(key: :snag, brand: "Snag", path_helper: :snag_path, category: :personal,
            tagline: "Report what's wrong with the site and follow it to a fix.")
  ].sort_by { |app| app.brand.downcase }.freeze

  def self.all = APPS

  def self.personal = APPS.select { |app| app.category == :personal }

  def self.professional = APPS.select { |app| app.category == :professional }

  def self.fetch(key)
    APPS.find { |app| app.key == key.to_sym } || raise(KeyError, "no app with key #{key}")
  end
end
