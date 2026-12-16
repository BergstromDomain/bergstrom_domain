# Controllers and routes

## Authentication and the public split

`Authentication` (`app/controllers/concerns/authentication.rb`) is in `ApplicationController`
and requires sign-in by default. Public reads opt out per action:

```ruby
allow_unauthenticated_access only: %i[index show]
before_action :resume_session_if_present   # so a signed-in user is still recognised there
```

See `app/controllers/events_controller.rb` and `app/controllers/cuisines_controller.rb`.
`SystemAdmin::` controllers use `SystemAdmin::BaseController#require_system_admin!` instead
of Policy.

## Policy in every action that writes

```ruby
def update
  unless Policy.new(current_user, @record).can_update?
    redirect_to index_path, alert: "Not authorised." and return
  end
  ...
end
```

- `new`/`create` check before a record exists, with the app symbol:
  `Policy.new(current_user, :recipes).can_create?` (`:event_tracker`, `:blog_posts`,
  `:recipes`, `:dossier`).
- A `before_action :set_policy` that builds `@policy` is fine, but each write action still has
  to check it. Building `@policy` and never checking it is the bug persona-permission-auditor
  blocks on.
- Redirect with `alert: "Not authorised."`; don't raise, don't `head :forbidden`.
- Reference data in the older apps is admin-only to change: `require_admin` before
  `new`/`create`.
- A visibility-scoped list starts from `Model.visible_to_users(current_user)` /
  `visible_to_visitors`, or `current_user.<records>` for "my" pages.

## Toastable

`app/controllers/concerns/toastable.rb`, included everywhere through `ApplicationController`:
`toast_created(record)`, `toast_updated(record, previous_label:)` (read the label before
`update`), `toast_deleted(record, info:)`, `toast_published`, `toast_unpublished`,
`toast_merged`, `toast_error(record)`. The model defines `to_toast_label`. Restore has no
helper: `flash[:success] = "#{record.to_toast_label} has been successfully restored"`.
Validation failures re-render with `status: :unprocessable_entity`.

## Soft-delete actions

`app/controllers/dossier/contributions_controller.rb` and its block in `config/routes.rb`:

```ruby
resources :contributions do
  get  :deleted, on: :collection
  post :restore, on: :member
end
```

- `destroy`: Policy `can_delete?`, then `record.soft_delete!`, `toast_deleted`, redirect to the
  index.
- `deleted`: the discarded records the user may restore, `order(deleted_at: :desc)`; admins see
  everyone's in the apps where only admins restore (Recipes: `app/controllers/recipes_controller.rb`).
- `restore`: `Model.discarded.find(params[:id])`, Policy `can_update?`, `restore!`, redirect to
  the deleted page.
- Left nav: a "Deleted <Plural>" link with the `trash-2` icon in the ACTIONS section.

## Reference data

**Dossier:** subclass `Dossier::ReferenceDataController`
(`app/controllers/dossier/reference_data_controller.rb`). The subclass sets hooks only; the
shared views in `app/views/dossier/reference_data/` render index, show (half width), new and
edit.

```ruby
# app/controllers/dossier/industries_controller.rb
class Dossier::IndustriesController < Dossier::ReferenceDataController
  private

  def model_class = Dossier::Industry
  def subtitle    = "Each Organisation belongs to one Industry, used for experience by industry."
end
```

- Model: `include Dossier::NamedReferenceData` (`app/models/dossier/industry.rb`); table
  `dossier_<plural>` with `name`, `description`, `slug` (unique index).
- Extra fields: `permitted_attributes`, a `app/views/dossier/<plural>/_fields.html.erb` partial,
  `details(record)` rows (`app/controllers/dossier/employment_types_controller.rb`).
- `content_creators_can_create = true` only when Content Creators need to add them for their
  own records (Organisations, Skills); otherwise only admins create.
- Route: add the plural to the `resources :credential_types, :employment_types, ...` line in
  the `dossier` namespace of `config/routes.rb`.
- Specs: a factory plus `it_behaves_like "Dossier reference data pages", content_creators_can_create: false`
  (`spec/features/dossier/industries_spec.rb`,
  `spec/support/shared_examples/dossier_reference_data_pages.rb`), and the model spec's
  `it_behaves_like "Dossier named reference data"`
  (`spec/support/shared_examples/dossier_named_reference_data.rb`).
- Left nav: a link under the Dossier VIEWS "Reference Data" h3 and an "Add A/An <Singular>"
  link under the ACTIONS "Reference Data" h3 (admins only).

**Occasions, Chronicle, Cookbook:** one full controller per model, each mirroring its
neighbours (`app/controllers/cuisines_controller.rb`, `app/controllers/event_types_controller.rb`,
`app/controllers/blog_categories_controller.rb`), with its own views. Follow the app's own
controller.

**A new app:** don't subclass the Dossier controller (it looks up `Dossier::Assignment` and
`Dossier::ExperienceCalculator`, and its views render Dossier partials). The first new app with
reference data extracts an app-neutral base; plan it in that feature doc.

## Navigable

`include Navigable` (`app/controllers/concerns/navigable.rb`) sets `@show_left_nav` and the
left nav section. Controllers under `dossier/` are matched by path; any other new controller
must be added to `left_nav_section_for`, or the page shows the wrong app's left nav.

## Start pages

Each app's Settings page lets a user pick the page the app opens on. A new list page in
Occasions, Chronicle or Cookbook (reference data included) usually becomes a choice: a `when`
line in that app's `*_start_page_url` in `app/controllers/concerns/authentication.rb`, and an
option in the app's settings view (`app/views/settings/cookbook_settings.html.erb`), with
their specs.

## ReturnTo

`app/controllers/concerns/return_to.rb`: a `return_to` query param that sends a Show page's
Back button to where the reader came from (Browse, Filter, My Recipes). Views call
`return_to_or(fallback_path)`. Only relative paths on this site are honoured.

## Browse drill-down (any app)

`app/services/browse_tree.rb` + `Browsable` (`app/controllers/concerns/browsable.rb`) +
`app/views/shared/browse/`. The controller describes its levels with `BrowseTree::Level`
(the first a reference-data association listing every record, zero counts included; later
ones optional string columns), passes an already visibility-scoped relation to
`load_browse_tree`, and supplies its own card partial. Reference usage:
`BlogPostsController#index` and `#browse_levels` (Category › Subject › Topic). Every selected
level shows a newest-first preview panel; the leaf shows a breadcrumb instead of the tree.

## Filtering

`BlogPostFilterable`, `RecipeFilterable` and `PeopleEventsFilterable` in
`app/controllers/concerns/` hold each app's Filter page query, kept apart so the app's export can
reuse it. A new Filter page gets its own `<Model>Filterable`, with a whitelist of sort
columns (`FILTER_SORT_COLUMNS`).

## PDFs

`PdfDownloadable` (`app/controllers/concerns/pdf_downloadable.rb`): `render_pdf(template:,
assigns:)` renders a view without layout and hands it to `PdfRenderingService`. Used by Blog
Post, Recipe and Dossier CV PDFs.
