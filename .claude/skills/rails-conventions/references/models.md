# Models, migrations and jobs

Each pattern: when to use it, the file to copy, and what goes wrong.

## Soft delete

**When:** content a user deletes and may want back: Blog Post, Recipe, and Dossier's
Engagement, Assignment, Achievement and Contribution. Reference data is deleted for real, with
`dependent: :restrict_with_error` on its `has_many` and `toast_error` when it's in use (see
`app/models/dossier/industry.rb`).

It's hand-rolled. There is no discard or paranoia gem, no `default_scope`, and `destroy` is
not overridden: `destroy` still deletes for real, which is what the purge job calls.

**Copy:**
- Migration: `db/migrate/20261107120000_add_deleted_at_to_dossier_assignments.rb`, a
  `deleted_at` datetime with an index.
- Model: `app/models/dossier/contribution.rb`:
  - `DELETION_RETENTION_PERIOD = 30.days`
  - `scope :kept, -> { where(deleted_at: nil) }` and `scope :discarded, -> { where.not(deleted_at: nil) }`
  - `soft_delete!` and `restore!` with `update_columns`, and `purge_at` (deleted_at + the period).
  - Older models (`app/models/recipe.rb`, `app/models/blog_post.rb`) set `deleted_at` in the
    controller instead; new code uses the model methods.
- Purge job: `app/jobs/purge_deleted_dossier_contributions_job.rb`, named
  `PurgeDeleted<Plural>Job`, `queue_as :default`, `discarded.where(deleted_at: ..PERIOD.ago).destroy_all`.
  `destroy_all`, not `delete_all`, so `dependent: :destroy` and attachments go too.
- Schedule: one entry per job under `production:` in `config/recurring.yml`
  (`purge_deleted_<plural>:`, `class:`, `queue: default`, `schedule: every day at 3am`).
- Job spec: `spec/jobs/purge_deleted_dossier_contributions_job_spec.rb`: older than 30 days
  goes, younger stays, kept stays, and an Edge Case that reads `config/recurring.yml`.
- Controller and routes: see `references/controllers.md` (destroy → `soft_delete!`, a
  `deleted` collection page and a `restore` member action).

**Gotchas:**
- Every list, count and look-up of other people's records uses `.kept`. A missing `.kept` shows
  deleted records; it's the commonest bug here.
- A child of a soft-deleted parent is hidden with it, through `hidden?`
  (`app/models/dossier/achievement.rb`, `app/models/dossier/assignment.rb`). `Policy#can_read?`
  uses `hidden?` when the model has it, else `deleted_at`, and lets only admins read it.
- `Dossier::Credential` has no `deleted_at`. Its `kept` scope means "not under a deleted
  Engagement or Assignment". Don't copy it as a soft-delete example.

## Dossier::Dated: dates known to the day, the month or the year

**When:** any Dossier date the user may only know roughly. Never add a plain `date` column with
hand-written month parsing, or a `date_select`.

`app/models/concerns/dossier/dated.rb`. Including it gives the model **start and end dates**
(`start_on`/`start_precision`, `end_on`/`end_precision`), a `newest_first` scope, `current?`,
`date_range`, `formatted_start`/`formatted_end`, and a required start unless the model
overrides `start_required?`. Included by Engagement, Assignment, Contribution and Credential.

**One more date on a model that already includes it:** `dated_edge :<edge>`, as
`app/models/dossier/credential.rb` does with `dated_edge :expires`. It needs two columns, as
the expiry got in `db/migrate/20261105200000_create_dossier_credential_types.rb`:

```ruby
add_column :dossier_credentials, :expires_on,        :date
add_column :dossier_credentials, :expires_precision, :string, null: false, default: "month"
```

It adds `<edge>_month`/`<edge>_day` (code: "2019-03" + "15") and `<edge>_year`/
`<edge>_month_number` (forms) accessors and validates the precision. Don't include `Dossier::Dated`
a second time, and don't call `dated_edge` on a model that doesn't include it.

**Form, params and display:**
- Form: `render "dossier/shared/date_fields", f: f, record: record, edge: :<edge>, label: "<Label>"`
  (`app/views/dossier/shared/_date_fields.html.erb`; see `app/views/dossier/credentials/_form.html.erb`).
- Params: permit `:<edge>_year, :<edge>_month_number, :<edge>_day`, never `:<edge>_on`
  (`app/controllers/dossier/credentials_controller.rb`).
- Display: month precision shows "Mar 2019", day "15 Mar 2019", year "2019". Use the concern's
  private `format_dossier_date(date, precision)` through a small public method on the model
  (as `formatted_start` does), not a hard-coded `strftime`.
- `self.year_precision = true` allows a bare year (`app/models/dossier/contribution.rb`).

## friendly_id

19 models have slugs: Person, Event, Event Type, Social Media Platform, Blog Post, Blog
Category, Recipe, Cuisine, Food Type, Language, Guide Page, and in Dossier Location, Skill,
Skill Category and everything that includes `Dossier::NamedReferenceData`.
- New: `extend FriendlyId`, `friendly_id :name, use: [ :slugged, :history ]`, a `slug` column
  with a unique index, and `should_generate_new_friendly_id?` returning `name_changed? || super`
  so a rename gets a new slug (`app/models/event_type.rb`).
- Look up with `.friendly.find`. Models without friendly_id use `.find`.

## Classifiable, Policy and AppPermission

`app/models/concerns/classifiable.rb`: `classification` (restricted / contacts / unrestricted),
`belongs_to :user`, the `visible_to_visitors` / `visible_to_users(user)` / `visible_to_admins`
scopes. Use it on user-owned content that others may see (Event, Person, Blog Post, Recipe,
and most Dossier records). `app/models/policy.rb` reads it.
- A new app or a new top-level model outside an existing app's namespace needs a line in
  `Policy#app_name_for`, or its AppPermission overrides are ignored. Dossier models are matched
  by namespace.
- Blog Post and Recipe drafts are visible only to the owner and admins, whatever the
  classification.

## Other model concerns

| Concern | Gives | Used by | Note |
|---|---|---|---|
| `Auditable` | `belongs_to :updater` | Event, Person | The controller sets `record.updater = current_user`; shown by `app/views/shared/_audit_info.html.erb` |
| `Commentable` | polymorphic `has_many :comments` | Blog Post, Recipe | Show page renders `app/views/shared/_comments_panel.html.erb` |
| `Likeable` | polymorphic `has_many :likes`, `like_score`, `current_user_face` | Blog Post, Recipe | Reactions panel partials in `app/views/shared/` |
| `MarkdownRenderable` | `rendered_body` (Commonmarker) | Blog Post, Recipe, Guide Page | Reads `body` |
| `Flaggable` | a single-emoji `flag`, validated | Cuisine, Language | |
| `Dossier::NamedReferenceData` | name, slug, case-insensitive uniqueness, `alphabetical`, `to_toast_label` | Dossier reference data | See `references/controllers.md` |
| `Dossier::Sortable` | hand-made order in `position` | Achievement, Assignment | |
| `Dossier::SkillTags` | `skills_text` matched to Skills | Achievement, Contribution, Credential | |
| `Dossier::CvSelectable` | CV Variant ticks | records a CV can include | |

## Occasions domain details

- `Person` and `Event` are many-to-many through `EventPerson`. Destroying the last
  `EventPerson` of an Event destroys the Event (`EventPerson#destroy_event_if_no_people_remain`).
- `Event` belongs to `EventType`, whose icon is a Lucide name validated against
  `LucideRails::IconProvider`.
- `Person#full_name` is virtual (first, middle, last joined). Its uniqueness is checked
  case-insensitively in Ruby (`full_name_must_be_unique`), an O(n) scan.
- People are bucketed A–Z plus Å, Ä, Ö (`Person::BUCKET_LETTERS`) by last name, else first
  name. Name sorting uses a Swedish collation added by
  `db/migrate/20260717063812_add_swedish_collation_to_people_names.rb`, not Ruby sorting.

## Import and export (Occasions)

`app/services/export_service.rb`, `app/services/import_service.rb` and
`app/services/import_template_service.rb` round-trip people and events through a fixed CSV
layout (`ExportService::HEADERS`). Export scope is a list of classifications
(`:unrestricted, :contacts`). Import always creates `restricted` records and matches existing
people, events and event types by case-insensitive name. Chronicle and Cookbook have their own
export controllers (`app/controllers/blog_exports_controller.rb`,
`app/controllers/recipe_exports_controller.rb`).
