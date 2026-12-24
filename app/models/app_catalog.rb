# app/models/app_catalog.rb
#
# The site's built apps, each with its category (Personal or Professional) and
# its tag line. The top nav builds its two app menus from it, and each app's
# landing page shows the tag line as its subtitle, so the two always match.
#
# Changed by a commit, not in the app. `key` is the app's AppPermission
# app_name; `path_helper` names its landing page route.
#
# UPCOMING holds the planned apps the home page shows as "Coming Soon": each
# has a plan doc with a tag line and a landing image, and isn't built yet.
# `plan` is the doc's name (docs/context-prompts/future/<plan>_App.md and
# docs/design/landing-pages/<plan>_Landingpage_Wide.png). The site doesn't read
# those files; spec/models/app_catalog_upcoming_spec.rb does, and fails when
# this list and the docs disagree.
#
# Every app in both lists has a home page card image, app/assets/images/<thumbnail>
# (app-thumbnails/<slug>.jpg, a 960×540 centre crop of its landing image);
# spec/models/app_catalog_thumbnails_spec.rb checks each one is there.
module AppCatalog
  CATEGORIES = %i[personal professional].freeze

  App = Data.define(:key, :brand, :path_helper, :category, :tagline) do
    def initialize(key:, brand:, path_helper:, category:, tagline:)
      key = key&.to_sym
      category = category&.to_sym
      unless AppPermission.app_names.key?(key.to_s)
        raise ArgumentError, "#{key.inspect} is not an AppPermission app name (#{brand})"
      end
      raise ArgumentError, "unknown category #{category.inspect} for #{brand}" unless CATEGORIES.include?(category)
      raise ArgumentError, "#{brand} needs a tag line" if tagline.blank?

      super
    end

    def slug = brand.downcase.gsub(/[^a-z0-9]+/, "_")

    def thumbnail = "app-thumbnails/#{slug}.jpg"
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

  Upcoming = Data.define(:plan, :brand, :category, :tagline) do
    def initialize(plan:, brand:, category:, tagline:)
      category = category&.to_sym
      raise ArgumentError, "an upcoming app needs a brand" if brand.blank?
      raise ArgumentError, "unknown category #{category.inspect} for #{brand}" unless CATEGORIES.include?(category)
      raise ArgumentError, "#{brand} needs a tag line" if tagline.blank?

      super
    end

    def slug = plan.downcase

    def thumbnail = "app-thumbnails/#{slug}.jpg"
  end

  UPCOMING = [
    Upcoming.new(plan: "Agentic_Engineering", brand: "Agentic Engineering", category: :professional,
                 tagline: "Connect AI agents to real tools with MCP, and review the code they write."),
    Upcoming.new(plan: "AI_Governance", brand: "AI Governance", category: :professional,
                 tagline: "Set the guardrails for using AI in testing, and plan with real gains."),
    Upcoming.new(plan: "AI_Assisted_Testing", brand: "AI-Assisted Testing", category: :professional,
                 tagline: "Put AI agents to work in test delivery, and measure the gain."),
    Upcoming.new(plan: "AI_Evaluation", brand: "AI Evaluation", category: :professional,
                 tagline: "Measure AI quality with test datasets, metrics and release thresholds."),
    Upcoming.new(plan: "Continuous_Quality", brand: "Continuous Quality", category: :professional,
                 tagline: "Automate tests in the pipeline, and gate every release on evidence."),
    Upcoming.new(plan: "Gallery", brand: "Gallery", category: :personal,
                 tagline: "Keep, sort, and share your photos and videos."),
    Upcoming.new(plan: "Logbook", brand: "Logbook", category: :personal,
                 tagline: "Log your climbs, hikes, runs and rides, and see how far you've come."),
    Upcoming.new(plan: "Meeple", brand: "Meeple", category: :personal,
                 tagline: "Track the board games you own, play, and love."),
    Upcoming.new(plan: "Relay", brand: "Relay", category: :personal,
                 tagline: "Bring your social media posts together in one stream."),
    Upcoming.new(plan: "Songbook", brand: "Songbook", category: :personal,
                 tagline: "Collect the songs you sing together, lyrics and all."),
    Upcoming.new(plan: "Tasting", brand: "Tasting", category: :personal,
                 tagline: "Remember what you tasted and what you thought of it."),
    Upcoming.new(plan: "Verse", brand: "Verse", category: :personal,
                 tagline: "Keep the poems you write and the ones worth keeping."),
    Upcoming.new(plan: "Voyage", brand: "Voyage", category: :personal,
                 tagline: "Plan trips, pack, and keep the journey.")
  ].sort_by { |app| app.brand.downcase }.freeze

  def self.all = APPS

  def self.personal = APPS.select { |app| app.category == :personal }

  def self.professional = APPS.select { |app| app.category == :professional }

  def self.upcoming = UPCOMING

  def self.upcoming_personal = UPCOMING.select { |app| app.category == :personal }

  def self.upcoming_professional = UPCOMING.select { |app| app.category == :professional }

  def self.fetch(key)
    APPS.find { |app| app.key == key.to_sym } || raise(KeyError, "no app with key #{key}")
  end
end
