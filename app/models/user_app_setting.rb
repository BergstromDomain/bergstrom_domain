# app/models/user_app_setting.rb
class UserAppSetting < ApplicationRecord
  belongs_to :user
  # Cookbook only — the Language a new Recipe starts with.
  belongs_to :default_language, class_name: "Language", optional: true

  DISPLAY_NAMES = {
    "event_tracker" => "Occasions",
    "blog_posts"    => "Chronicle",
    "recipes"       => "Cookbook",
    "dossier"       => "Dossier",
    "docket"        => "Docket",
    "snag"          => "Snag"
  }.freeze

  # Apps with a real, user-visible landing page today — Photo Albums is an enum
  # placeholder only (see CLAUDE.md), so it's excluded until it actually ships.
  # Dossier is left out until it has a per-user setting of its own.
  # Docket and Snag are left out until they have a per-user setting of their own.
  LIVE_APPS = %w[event_tracker blog_posts recipes].freeze

  enum :app_name, {
    event_tracker: "event_tracker",
    blog_posts:    "blog_posts",
    recipes:       "recipes",
    dossier:       "dossier",
    docket:        "docket",
    snag:          "snag",
    photo_albums:  "photo_albums"
  }, validate: true

  enum :default_classification, {
    restricted:   "restricted",
    contacts:     "contacts",
    unrestricted: "unrestricted"
  }, validate: true

  validates :app_name, presence: true, uniqueness: { scope: :user_id }

  # Dossier only — which Engagements the Timeline shows.
  TIMELINE_KINDS = %w[professional personal].freeze

  def timeline_kinds = TIMELINE_KINDS.select { |kind| self[:"timeline_#{kind}"] }

  # Unknown kinds are dropped.
  def timeline_kinds=(kinds)
    TIMELINE_KINDS.each { |kind| self[:"timeline_#{kind}"] = Array(kinds).include?(kind) }
  end

  # The saved default, else English; nil only if neither exists.
  def effective_default_language
    default_language || Language.find_by(code: "en")
  end

  def self.display_name_for(app_name)
    DISPLAY_NAMES.fetch(app_name.to_s, app_name.to_s.humanize)
  end

  # [["Chronicle", "blog_posts"], ["Occasions", "event_tracker"]] — sorted alphabetically
  # by display name, for use in Start Page dropdowns.
  def self.live_apps_by_display_name
    LIVE_APPS.map { |app_name| [ display_name_for(app_name), app_name ] }.sort_by(&:first)
  end
end
