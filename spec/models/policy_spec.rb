# spec/models/policy_spec.rb
require "rails_helper"

RSpec.describe Policy do
  # ── Helpers ───────────────────────────────────────────────────────────────
  let(:owner)           { create(:user, :content_creator) }
  let(:other_user)      { create(:user, :content_creator) }
  let(:app_user)        { create(:user) }
  let(:admin)           { create(:user, :admin) }
  let(:system_admin)    { create(:user, :system_admin) }
  let(:event_type)      { create(:event_type) }
  let(:person)          { create(:person) }

  let(:owned_event) do
    create(:event,
      title:          "Metallica - Master of Puppets",
      day:            27,
      month:          3,
      year:           1986,
      event_type:     event_type,
      people:         [ person ],
      user:           owner,
      classification: "unrestricted")
  end

  let(:contacts_event) do
    create(:event,
      title:          "Metallica - Ride the Lightning",
      day:            27,
      month:          7,
      year:           1984,
      event_type:     event_type,
      people:         [ person ],
      user:           owner,
      classification: "contacts")
  end

  let(:restricted_event) do
    create(:event,
      title:          "Metallica - Kill Em All",
      day:            25,
      month:          7,
      year:           1983,
      event_type:     event_type,
      people:         [ person ],
      user:           owner,
      classification: "restricted")
  end

  # ── can_read? ─────────────────────────────────────────────────────────────
  describe "#can_read?" do
    context "Unrestricted content" do
      it "Returns true for visitors (nil user)" do
        policy = Policy.new(nil, owned_event)
        expect(policy.can_read?).to be true
      end

      it "Returns true for any authenticated user" do
        policy = Policy.new(app_user, owned_event)
        expect(policy.can_read?).to be true
      end
    end

    context "Contacts content" do
      it "Returns false for visitors" do
        policy = Policy.new(nil, contacts_event)
        expect(policy.can_read?).to be false
      end

      it "Returns false for a user who is not a confirmed contact" do
        policy = Policy.new(other_user, contacts_event)
        expect(policy.can_read?).to be false
      end

      it "Returns true for the owner" do
        policy = Policy.new(owner, contacts_event)
        expect(policy.can_read?).to be true
      end

      it "Returns true for a confirmed contact of the owner" do
        Contact.create!(user: owner, contact: other_user, status: "confirmed")
        policy = Policy.new(other_user, contacts_event)
        expect(policy.can_read?).to be true
      end

      it "Returns true for an admin" do
        policy = Policy.new(admin, contacts_event)
        expect(policy.can_read?).to be true
      end
    end

    context "Restricted content" do
      it "Returns false for visitors" do
        policy = Policy.new(nil, restricted_event)
        expect(policy.can_read?).to be false
      end

      it "Returns false for an app_user who is not the owner" do
        policy = Policy.new(app_user, restricted_event)
        expect(policy.can_read?).to be false
      end

      it "Returns true for the owner" do
        policy = Policy.new(owner, restricted_event)
        expect(policy.can_read?).to be true
      end

      it "Returns true for an admin" do
        policy = Policy.new(admin, restricted_event)
        expect(policy.can_read?).to be true
      end
    end

    context "Blog post drafts" do
      let(:unrestricted_draft) { create(:blog_post, :unrestricted, user: owner) }

      it "Returns true for the author, even though the post is unrestricted" do
        policy = Policy.new(owner, unrestricted_draft)
        expect(policy.can_read?).to be true
      end

      it "Returns true for a co-author" do
        unrestricted_draft.blog_post_authors.create!(user: other_user)
        policy = Policy.new(other_user, unrestricted_draft)
        expect(policy.can_read?).to be true
      end

      it "Returns false for anyone else, even though the post is unrestricted" do
        policy = Policy.new(app_user, unrestricted_draft)
        expect(policy.can_read?).to be false
      end

      it "Returns false for visitors" do
        policy = Policy.new(nil, unrestricted_draft)
        expect(policy.can_read?).to be false
      end

      it "Returns true for an admin" do
        policy = Policy.new(admin, unrestricted_draft)
        expect(policy.can_read?).to be true
      end

      it "Falls back to normal classification rules once published" do
        unrestricted_draft.update!(published_at: Time.current, blog_category: create(:blog_category))
        policy = Policy.new(app_user, unrestricted_draft)
        expect(policy.can_read?).to be true
      end
    end

    context "Recipe drafts" do
      let(:unrestricted_draft) { create(:recipe, :unrestricted, user: owner) }

      it "Returns true for the owner, even though the recipe is unrestricted" do
        expect(Policy.new(owner, unrestricted_draft).can_read?).to be true
      end

      it "Returns false for anyone else, even though the recipe is unrestricted" do
        expect(Policy.new(app_user, unrestricted_draft).can_read?).to be false
      end

      it "Returns false for visitors" do
        expect(Policy.new(nil, unrestricted_draft).can_read?).to be false
      end

      it "Returns true for an admin" do
        expect(Policy.new(admin, unrestricted_draft).can_read?).to be true
      end

      it "Falls back to normal classification rules once published" do
        unrestricted_draft.update_column(:published_at, Time.current)
        expect(Policy.new(app_user, unrestricted_draft).can_read?).to be true
      end
    end

    context "A discarded blog post" do
      let(:discarded_post) do
        create(:blog_post, :unrestricted, :published, user: owner, deleted_at: Time.current)
      end

      it "Returns false for the author, even though it's their own unrestricted published post" do
        policy = Policy.new(owner, discarded_post)
        expect(policy.can_read?).to be false
      end

      it "Returns false for a co-author" do
        discarded_post.blog_post_authors.create!(user: other_user)
        policy = Policy.new(other_user, discarded_post)
        expect(policy.can_read?).to be false
      end

      it "Returns false for a stranger" do
        policy = Policy.new(app_user, discarded_post)
        expect(policy.can_read?).to be false
      end

      it "Returns false for visitors" do
        policy = Policy.new(nil, discarded_post)
        expect(policy.can_read?).to be false
      end

      it "Returns true for an admin" do
        policy = Policy.new(admin, discarded_post)
        expect(policy.can_read?).to be true
      end
    end

    context "A snag (its reporter and admins only)" do
      let(:snag) { create(:snag, user: app_user) }

      it "Lets its reporter, an admin and a system_admin read it" do
        [ app_user, admin, system_admin ].each do |user|
          expect(Policy.new(user, snag).can_read?).to be(true), user.role
        end
      end

      it "Refuses a guest, another app_user and a content_creator" do
        expect(Policy.new(nil, snag).can_read?).to be false
        expect(Policy.new(create(:user), snag).can_read?).to be false
        expect(Policy.new(owner, snag).can_read?).to be false
      end
    end
  end

  describe "#can_create?" do
    context "With no record (app symbol passed)" do
      it "Returns false for a nil user" do
        policy = Policy.new(nil, :event_tracker)
        expect(policy.can_create?).to be false
      end

      it "Returns false for an app_user" do
        policy = Policy.new(app_user, :event_tracker)
        expect(policy.can_create?).to be false
      end

      it "Returns true for a content_creator" do
        policy = Policy.new(owner, :event_tracker)
        expect(policy.can_create?).to be true
      end

      it "Returns true for an admin" do
        policy = Policy.new(admin, :event_tracker)
        expect(policy.can_create?).to be true
      end

      it "Returns true for a system_admin" do
        policy = Policy.new(system_admin, :event_tracker)
        expect(policy.can_create?).to be true
      end
    end

    context "With an AppPermission override" do
      it "Returns true for an app_user when override grants can_create" do
        create(:app_permission, user: app_user, app_name: "event_tracker", can_create: true)
        policy = Policy.new(app_user, :event_tracker)
        expect(policy.can_create?).to be true
      end

      it "Returns false for a content_creator when override revokes can_create" do
        create(:app_permission, user: owner, app_name: "event_tracker", can_create: false)
        policy = Policy.new(owner, :event_tracker)
        expect(policy.can_create?).to be false
      end

      it "Ignores overrides for system_admin — always true" do
        create(:app_permission, user: system_admin, app_name: "event_tracker", can_create: false)
        policy = Policy.new(system_admin, :event_tracker)
        expect(policy.can_create?).to be true
      end

      it "Applies a Cookbook override to Recipes and to every Cookbook reference-data type" do
        create(:app_permission, user: owner, app_name: "recipes", can_create: false)

        [ :recipes, build(:recipe), build(:cuisine), build(:food_type), build(:language) ].each do |resource|
          expect(Policy.new(owner, resource).can_create?).to be(false), "expected #{resource.inspect} to use the recipes override"
        end
      end

      it "Never applies a Cookbook override to another app" do
        create(:app_permission, user: owner, app_name: "recipes", can_create: false)
        expect(Policy.new(owner, build(:blog_post)).can_create?).to be true
      end
    end

    context "Dossier (Content Creator and above)" do
      it "Returns false for a guest" do
        expect(Policy.new(nil, :dossier).can_create?).to be false
      end

      it "Returns false for an app_user" do
        expect(Policy.new(app_user, :dossier).can_create?).to be false
      end

      it "Returns true for a content_creator, an admin and a system_admin" do
        [ owner, admin, system_admin ].each do |user|
          expect(Policy.new(user, :dossier).can_create?).to be(true), user.role
        end
      end

      it "Applies a Dossier override, granting an app_user" do
        create(:app_permission, user: app_user, app_name: "dossier", can_create: true)
        expect(Policy.new(app_user, :dossier).can_create?).to be true
      end

      it "Applies a Dossier override, revoking a content_creator" do
        create(:app_permission, user: owner, app_name: "dossier", can_create: false)
        expect(Policy.new(owner, :dossier).can_create?).to be false
      end

      it "Applies a Dossier override to every Dossier model" do
        create(:app_permission, user: owner, app_name: "dossier", can_create: false)

        [ build(:dossier_organisation), build(:dossier_skill), build(:dossier_industry) ].each do |resource|
          expect(Policy.new(owner, resource).can_create?).to be(false), "expected #{resource.class} to use the dossier override"
        end
      end

      it "Lets only admins update or delete Dossier reference data" do
        organisation = create(:dossier_organisation)
        expect(Policy.new(owner, organisation).can_update?).to be false
        expect(Policy.new(owner, organisation).can_delete?).to be false
        expect(Policy.new(admin, organisation).can_update?).to be true
        expect(Policy.new(admin, organisation).can_delete?).to be true
      end

      it "Never applies another app's override to Dossier" do
        create(:app_permission, user: owner, app_name: "recipes", can_create: false)
        expect(Policy.new(owner, :dossier).can_create?).to be true
      end
    end

    context "Docket (Content Creator and above)" do
      it "Returns false for a guest" do
        expect(Policy.new(nil, :docket).can_create?).to be false
      end

      it "Returns false for an app_user" do
        expect(Policy.new(app_user, :docket).can_create?).to be false
      end

      it "Returns true for a content_creator, an admin and a system_admin" do
        [ owner, admin, system_admin ].each do |user|
          expect(Policy.new(user, :docket).can_create?).to be(true), user.role
        end
      end

      it "Applies a Docket override, granting an app_user" do
        create(:app_permission, user: app_user, app_name: "docket", can_create: true)
        expect(Policy.new(app_user, :docket).can_create?).to be true
      end

      it "Applies a Docket override, revoking a content_creator" do
        create(:app_permission, user: owner, app_name: "docket", can_create: false)
        expect(Policy.new(owner, :docket).can_create?).to be false
      end

      it "Never applies another app's override to Docket" do
        create(:app_permission, user: owner, app_name: "dossier", can_create: false)
        expect(Policy.new(owner, :docket).can_create?).to be true
      end
    end

    context "Snag (any signed-in user may report)" do
      it "Returns false for a guest" do
        expect(Policy.new(nil, :snag).can_create?).to be false
      end

      it "Returns true for an app_user, a content_creator, an admin and a system_admin" do
        [ app_user, owner, admin, system_admin ].each do |user|
          expect(Policy.new(user, :snag).can_create?).to be(true), user.role
        end
      end

      it "Applies a Snag override, revoking an app_user, a content_creator and an admin" do
        [ app_user, owner, admin ].each do |user|
          create(:app_permission, user: user, app_name: "snag", can_create: false)
          expect(Policy.new(user, :snag).can_create?).to be(false), user.role
        end
      end

      it "Lets a system_admin report even with a revoking Snag override" do
        create(:app_permission, user: system_admin, app_name: "snag", can_create: false)
        expect(Policy.new(system_admin, :snag).can_create?).to be true
      end

      it "Never applies another app's override to Snag" do
        create(:app_permission, user: app_user, app_name: "dossier", can_create: false)
        expect(Policy.new(app_user, :snag).can_create?).to be true
      end

      it "Treats a Snag record like the :snag symbol" do
        expect(Policy.new(app_user, Snag.new).can_create?).to be true
      end
    end
  end

  # ── can_update? ───────────────────────────────────────────────────────────
  describe "#can_update?" do
    context "A snag (admins any time, its reporter while New)" do
      let(:snag) { create(:snag, user: app_user) }

      it "Lets the reporter update their snag only while it's New, and admins any time" do
        expect(Policy.new(app_user, snag).can_update?).to be true
        snag.update!(status: "in_progress")
        expect(Policy.new(app_user, snag).can_update?).to be false
        [ admin, system_admin ].each do |user|
          expect(Policy.new(user, snag).can_update?).to be(true), user.role
        end
      end

      it "Never lets anyone else update the snag unless they are an admin" do
        expect(Policy.new(create(:user), snag).can_update?).to be false
        expect(Policy.new(owner, snag).can_update?).to be false
        expect(Policy.new(nil, snag).can_update?).to be false
      end

      it "Ignores a Snag override for updates: only New decides for the reporter" do
        create(:app_permission, user: app_user, app_name: "snag", can_update: true)
        snag.update!(status: "in_progress")
        expect(Policy.new(app_user, snag).can_update?).to be false

        AppPermission.find_by(user: app_user, app_name: "snag").update!(can_update: false)
        snag.update!(status: "new")
        expect(Policy.new(app_user, snag).can_update?).to be true
      end
    end

    context "Role defaults, no override" do
      it "Returns false for a nil user" do
        policy = Policy.new(nil, owned_event)
        expect(policy.can_update?).to be false
      end

      it "Returns false for an app_user" do
        policy = Policy.new(app_user, owned_event)
        expect(policy.can_update?).to be false
      end

      it "Returns true for the content_creator who owns the record" do
        policy = Policy.new(owner, owned_event)
        expect(policy.can_update?).to be true
      end

      it "Returns false for a content_creator who does not own the record" do
        policy = Policy.new(other_user, owned_event)
        expect(policy.can_update?).to be false
      end

      it "Returns true for an admin regardless of ownership" do
        policy = Policy.new(admin, owned_event)
        expect(policy.can_update?).to be true
      end

      it "Returns true for a system_admin regardless of ownership" do
        policy = Policy.new(system_admin, owned_event)
        expect(policy.can_update?).to be true
      end

      it "Returns false for a content_creator when resource is a symbol (no record)" do
        policy = Policy.new(owner, :event_tracker)
        expect(policy.can_update?).to be false
      end

      it "Returns true for a content_creator co-author who is not the primary author" do
        post = create(:blog_post, user: owner)
        post.blog_post_authors.create!(user: other_user)
        policy = Policy.new(other_user, post)
        expect(policy.can_update?).to be true
      end
    end

    context "With an AppPermission override" do
      it "Returns true for an app_user when override grants can_update on own record" do
        create(:app_permission, user: app_user, app_name: "event_tracker", can_update: true)
        event = create(:event,
          title:      "Metallica - Black Album",
          day:        12,
          month:      8,
          year:       1991,
          event_type: event_type,
          people:     [ person ],
          user:       app_user,
          classification: "unrestricted")
        policy = Policy.new(app_user, event)
        expect(policy.can_update?).to be true
      end

      it "Returns false for an admin when override revokes can_update" do
        create(:app_permission, user: admin, app_name: "event_tracker", can_update: false)
        policy = Policy.new(admin, owned_event)
        expect(policy.can_update?).to be false
      end

      it "Ignores overrides for system_admin — always true" do
        create(:app_permission, user: system_admin, app_name: "event_tracker", can_update: false)
        policy = Policy.new(system_admin, owned_event)
        expect(policy.can_update?).to be true
      end
    end
  end

  # ── can_delete? ───────────────────────────────────────────────────────────
  describe "#can_delete?" do
    context "A snag (never deleted)" do
      it "Lets no one delete a snag, not even its reporter or an admin" do
        snag = create(:snag, user: app_user)
        own = create(:snag, user: owner)
        [ app_user, admin, system_admin ].each do |user|
          expect(Policy.new(user, snag).can_delete?).to be(false), user.role
        end
        expect(Policy.new(owner, own).can_delete?).to be false
      end
    end

    context "Role defaults, no override" do
      it "Returns false for a nil user" do
        policy = Policy.new(nil, owned_event)
        expect(policy.can_delete?).to be false
      end

      it "Returns false for an app_user" do
        policy = Policy.new(app_user, owned_event)
        expect(policy.can_delete?).to be false
      end

      it "Returns true for the content_creator who owns the record" do
        policy = Policy.new(owner, owned_event)
        expect(policy.can_delete?).to be true
      end

      it "Returns false for a content_creator who does not own the record" do
        policy = Policy.new(other_user, owned_event)
        expect(policy.can_delete?).to be false
      end

      it "Returns true for an admin regardless of ownership" do
        policy = Policy.new(admin, owned_event)
        expect(policy.can_delete?).to be true
      end

      it "Returns true for a system_admin regardless of ownership" do
        policy = Policy.new(system_admin, owned_event)
        expect(policy.can_delete?).to be true
      end

      it "Returns true for a content_creator co-author who is not the primary author" do
        post = create(:blog_post, user: owner)
        post.blog_post_authors.create!(user: other_user)
        policy = Policy.new(other_user, post)
        expect(policy.can_delete?).to be true
      end
    end

    context "With an AppPermission override" do
      it "Returns true for a content_creator when override grants can_delete on another's record" do
        create(:app_permission, user: other_user, app_name: "event_tracker", can_delete: true)
        policy = Policy.new(other_user, owned_event)
        expect(policy.can_delete?).to be true
      end

      it "Returns false for an admin when override revokes can_delete" do
        create(:app_permission, user: admin, app_name: "event_tracker", can_delete: false)
        policy = Policy.new(admin, owned_event)
        expect(policy.can_delete?).to be false
      end

      it "Ignores overrides for system_admin — always true" do
        create(:app_permission, user: system_admin, app_name: "event_tracker", can_delete: false)
        policy = Policy.new(system_admin, owned_event)
        expect(policy.can_delete?).to be true
      end
    end
  end
end
