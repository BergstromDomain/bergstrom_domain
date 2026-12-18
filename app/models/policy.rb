# app/models/policy.rb
class Policy
  def initialize(user, resource)
    @user     = user
    @resource = resource
  end

  def can_read?
    # A snag has no classification: only its reporter and the admins see it.
    return !!(owner? || can_administer?) if @resource.is_a?(Snag)
    return false unless @resource.respond_to?(:classification)

    # A soft-deleted post is hidden from everyone but admins, regardless of
    # draft/published/classification — checked first since it overrides both
    # of the branches below.
    # hidden? also covers a record deleted with its parent (an Achievement
    # under a deleted Engagement).
    deleted = @resource.respond_to?(:hidden?) ? @resource.hidden? : @resource.respond_to?(:deleted_at) && @resource.deleted_at.present?
    return !!can_administer? if deleted

    # A draft BlogPost or Recipe is visible only to its authors/owner and
    # admins, regardless of classification — Classifiable's normal rules only
    # govern published ones.
    if (@resource.is_a?(BlogPost) || @resource.is_a?(Recipe)) && !@resource.published?
      return !!(owner? || can_administer?)
    end

    case @resource.classification
    when "unrestricted"
      true
    when "contacts"
      return false unless @user
      return true if owner? || can_administer?
      Contact.confirmed_between?(@user, @resource.user)
    when "restricted"
      return false unless @user
      owner? || can_administer?
    else
      false
    end
  end

  def can_create?
    return false unless @user
    return true if system_admin?

    override = app_permission
    return override.can_create if override
    # Any signed-in user may report a snag (Snag_App.md, Permissions Matrix).
    return true if app_name_for(@resource) == "snag"

    @user.content_creator? || @user.admin?
  end

  def can_update?
    return false unless @user
    return true if system_admin?
    # A snag: admins any time, its reporter only while it's New (Snag_App.md, Q-P1).
    return @user.can_administer? || (owner? && @resource.status_new?) if @resource.is_a?(Snag)
    override = app_permission
    return override.can_update if override
    @resource.respond_to?(:user_id) ? write_access_by_role? : admin_access?
  end

  def can_delete?
    return false unless @user
    # Snags are never deleted, by anyone.
    return false if @resource.is_a?(Snag)
    return true if system_admin?
    override = app_permission
    return override.can_delete if override
    @resource.respond_to?(:user_id) ? write_access_by_role? : admin_access?
  end

  private

  def write_access_by_role?
    return false unless record?
    @user.admin? || (@user.content_creator? && owner?)
  end

  def admin_access?
    @user.admin? || @user.system_admin?
  end

  def system_admin?
    @user&.system_admin?
  end

  def can_administer?
    @user&.can_administer?
  end

  def owner?
    return false unless record? && @user
    return @resource.authors.exists?(id: @user.id) if @resource.is_a?(BlogPost)
    @resource.user_id == @user.id
  end

  def record?
    @resource.is_a?(ApplicationRecord)
  end

  def app_permission
    return nil unless @user
    AppPermission.find_by(user: @user, app_name: app_name_for(@resource))
  end

  def app_name_for(resource)
    case resource
    when Event, EventType, Person, SocialMediaPlatform, :event_tracker then "event_tracker"
    when BlogPost, BlogCategory, :blog_posts      then "blog_posts"
    when Recipe, Cuisine, FoodType, Language, :recipes then "recipes"
    when :dossier, ->(r) { r.class.module_parent == Dossier } then "dossier"
    when :docket                                  then "docket"
    when Snag, :snag                              then "snag"
    when :photo_albums                            then "photo_albums"
    end
  end
end
