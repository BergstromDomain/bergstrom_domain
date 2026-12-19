# app/models/snag.rb
#
# A user's report of something wrong with the site, or something they'd like it to do. Seen only
# by its reporter and the admins (no classification), and never deleted: a snag that won't be
# fixed is closed as Won't Do. The Reporter, the date, Status (New) and Priority (Medium) are
# set by the system; only admins change Status and Priority (Snag_App.md, Block 1).
class Snag < ApplicationRecord
  SUMMARY_MAX_LENGTH = 120
  CORE_APP = "core".freeze
  CORE_LABEL = "Core (home page, sign-in, settings, other pages)".freeze

  belongs_to :user

  has_rich_text :description

  enum :kind,     { bug: "bug", new_feature: "new_feature", other: "other" }, default: :bug, validate: true
  enum :status,   { new: "new", in_progress: "in_progress", blocked: "blocked", done: "done", wont_do: "wont_do" },
                  default: :new, prefix: :status
  enum :priority, { critical: "critical", high: "high", medium: "medium", low: "low" }, default: :medium, prefix: :priority
  enum :source,   { user: "user", claude_code: "claude_code" }, default: :user, prefix: :source

  normalizes :summary, with: ->(summary) { summary.strip }

  validates :summary, presence: true, length: { maximum: SUMMARY_MAX_LENGTH }
  validates :description, presence: true
  validates :app, inclusion: { in: ->(_) { app_keys } }
  validates :kind, :status, :priority, :source, presence: true

  # The App dropdown: every built app in brand order, then Core.
  def self.app_options
    AppCatalog.all.map { |app| [ app.brand, app.key.to_s ] } + [ [ CORE_LABEL, CORE_APP ] ]
  end

  def self.app_keys = app_options.map(&:last)

  # My Snags (Block 2): newest first; the number breaks a tie between snags reported at the same moment.
  scope :newest_first, -> { order(created_at: :desc, id: :desc) }

  def app_label
    app == CORE_APP ? "Core" : AppCatalog.fetch(app).brand
  end

  def status_label
    status_wont_do? ? "Won't Do" : status.humanize.titleize
  end

  def kind_label = kind.humanize.titleize

  def to_toast_label = "Snag ##{id}"
end
