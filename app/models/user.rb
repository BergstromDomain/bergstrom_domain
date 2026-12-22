# app/models/user.rb
class User < ApplicationRecord
  include Roleable

  # ── Associations ──────────────────────────────────────────────────────────
  has_many :sessions, dependent: :destroy
  has_many :contacts, dependent: :destroy
  has_many :contact_users, through: :contacts, source: :contact
  has_many :blog_posts
  has_many :recipes
  has_many :snags, dependent: :restrict_with_error
  has_one  :dossier_profile, class_name: "Dossier::Profile", dependent: :destroy
  has_many :dossier_engagements, class_name: "Dossier::Engagement", dependent: :destroy
  has_many :dossier_credentials, class_name: "Dossier::Credential", dependent: :destroy
  has_many :dossier_contributions, class_name: "Dossier::Contribution", dependent: :destroy
  has_many :dossier_cv_variants, class_name: "Dossier::CvVariant", dependent: :destroy
  has_many :user_app_settings, dependent: :destroy

  has_many :person_mutes, dependent: :destroy
  has_many :muted_people, through: :person_mutes, source: :person
  has_many :event_mutes, dependent: :destroy
  has_many :muted_events, through: :event_mutes, source: :event
  has_many :event_type_mutes, dependent: :destroy
  has_many :muted_event_types, through: :event_type_mutes, source: :event_type

  # ── Active Storage ────────────────────────────────────────────────────────
  has_one_attached :profile_image do |attachable|
    attachable.variant :thumbnail, resize_to_fill: [ 200, 200 ]
  end

  # ── Enums ─────────────────────────────────────────────────────────────────
  enum :status, {
    pending:   "pending",
    active:    "active",
    suspended: "suspended"
  }, validate: true

  # ── Validations ───────────────────────────────────────────────────────────
  has_secure_password
  normalizes :email_address, with: ->(e) { e.strip.downcase }
  validates :email_address, presence: true,
                            uniqueness: { case_sensitive: false },
                            format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :first_name, presence: true
  validates :last_name,  presence: true
  validates :status,     presence: true

  # ── Email verification ────────────────────────────────────────────────────
  # The link in the verification email works for 24 hours, and only for the address it was sent to.
  EMAIL_VERIFICATION_VALID_FOR = 24.hours

  generates_token_for :email_verification, expires_in: EMAIL_VERIFICATION_VALID_FOR do
    email_address
  end

  def email_verified?
    email_verified_at.present?
  end

  # Keeps the first verification time when the link is used again.
  def verify_email!
    update!(email_verified_at: Time.current) unless email_verified?
  end

  # ── Helper methods ───────────────────────────────────────────────────────────
  def can_export?
    content_creator? || admin? || system_admin?
  end

  def app_settings_for(app_name)
    user_app_settings.find_or_initialize_by(app_name: app_name)
  end
end
