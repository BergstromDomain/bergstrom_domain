# app/models/snag.rb
#
# A user's report of something wrong with the site, or something they'd like it to do. Seen only
# by its reporter and the admins (no classification), and never deleted: a snag that won't be
# fixed is closed as Won't Do. The Reporter, the date, Status (New) and Priority (Medium) are
# set by the system; only admins change Status and Priority (Snag_App.md, Block 1). The reporter
# and the admins talk on it in comments (Block 4), which are never deleted either.
class Snag < ApplicationRecord
  include Commentable

  SUMMARY_MAX_LENGTH = 120
  FIXED_IN_MAX_LENGTH = 100
  OPEN_STATUSES = %w[new in_progress blocked].freeze
  SORT_COLUMNS = %w[number status priority app reported].freeze
  CORE_APP = "core".freeze
  CORE_LABEL = "Core (home page, sign-in, settings, other pages)".freeze

  belongs_to :user

  has_rich_text :description

  enum :kind,     { bug: "bug", new_feature: "new_feature", other: "other" }, default: :bug, validate: true
  enum :status,   { new: "new", in_progress: "in_progress", blocked: "blocked", done: "done", wont_do: "wont_do" },
                  default: :new, prefix: :status, validate: true
  enum :priority, { critical: "critical", high: "high", medium: "medium", low: "low" }, default: :medium, prefix: :priority,
                  validate: true
  enum :source,   { user: "user", claude_code: "claude_code" }, default: :user, prefix: :source

  normalizes :summary, with: ->(summary) { summary.strip }
  normalizes :fixed_in, with: ->(fixed_in) { fixed_in.strip.presence }

  validates :summary, presence: true, length: { maximum: SUMMARY_MAX_LENGTH }
  validates :description, presence: true
  validates :app, inclusion: { in: ->(_) { app_keys } }
  validates :kind, :status, :priority, :source, presence: true
  validates :fixed_in, length: { maximum: FIXED_IN_MAX_LENGTH }

  # The App dropdown: every built app in brand order, then Core.
  def self.app_options
    AppCatalog.all.map { |app| [ app.brand, app.key.to_s ] } + [ [ CORE_LABEL, CORE_APP ] ]
  end

  def self.app_keys = app_options.map(&:last)

  # My Snags (Block 2): newest first; the number breaks a tie between snags reported at the same moment.
  scope :newest_first, -> { order(created_at: :desc, id: :desc) }

  # All Snags (Block 3). Status starts at the open ones (New, In Progress, Blocked); "all" shows every
  # status. A value that isn't a known one (or a Reporter with no snags) is ignored, so a hand-made URL
  # can't break the page or filter on something the dropdowns can't show.
  def self.filtered(status: nil, app: nil, kind: nil, priority: nil, user_id: nil)
    scope = all
    scope = if status == "all" then scope
    elsif statuses.key?(status) then scope.where(status: status)
    else scope.where(status: OPEN_STATUSES)
    end
    scope = scope.where(app: app) if app_keys.include?(app)
    scope = scope.where(kind: kind) if kinds.key?(kind)
    scope = scope.where(priority: priority) if priorities.key?(priority)
    scope = scope.where(user_id: user_id) if user_id.to_s.match?(/\A\d+\z/) && exists?(user_id: user_id)
    scope
  end

  # Status sorts in workflow order, Priority from Critical down, App by its name (Core last); ties are
  # broken newest first. Unknown columns fall back to the date; a stored value no longer in its list
  # (an app that was retired) ranks after all the known ones.
  def self.sorted_by(column, direction)
    dir = direction == "asc" ? "ASC" : "DESC"
    order_sql =
      case column
      when "number"   then "snags.id #{dir}"
      when "status"   then "#{rank_sql('status', statuses.keys)} #{dir}"
      when "priority" then "#{rank_sql('priority', priorities.keys)} #{dir}"
      when "app"      then "#{rank_sql('app', app_keys)} #{dir}"
      else "snags.created_at #{dir}"
      end
    order(Arel.sql(order_sql)).order(created_at: :desc, id: :desc)
  end

  def self.rank_sql(column, values)
    whens = values.each_with_index.map { |value, index| "WHEN #{connection.quote(value)} THEN #{index}" }
    "CASE snags.#{column} #{whens.join(' ')} ELSE #{values.size} END"
  end
  private_class_method :rank_sql

  def app_label
    app == CORE_APP ? "Core" : AppCatalog.fetch(app).brand
  end

  def status_label
    status_wont_do? ? "Won't Do" : status.humanize.titleize
  end

  def kind_label = kind.humanize.titleize

  def priority_label = priority.humanize

  def to_toast_label = "Snag ##{id}"
end
