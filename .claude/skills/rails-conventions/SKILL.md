---
name: rails-conventions
description: How app code is written on bergstromdomain.com, the patterns to copy rather than invent. Load it before writing or changing models, migrations, controllers, routes, views, partials, jobs, the left nav or CSS under app/, config/ or db/migrate, and when reviewing such a change. Covers soft delete (deleted_at, kept/discarded, 30-day purge jobs in config/recurring.yml), Dossier::Dated day/month/year dates and dated_edge, friendly_id look-ups, Classifiable and Policy checks in every write action, allow_unauthenticated_access, Toastable, ReturnTo, Navigable, reference-data controllers (Dossier's shared base vs one per app), Browse, import/export, the left nav shape, page sizing, button labels (title case, plain Back, Write/Create/Add), application.css as the only stylesheet. Use it whenever you're about to add a model, column, date, page, button, nav link, controller action, job or reference-data type, even if the request doesn't mention conventions. Not for planning (feature-plan), test lists (test-case-design) or data loads (data-import).
---

# Rails conventions

This app has its own way of doing soft delete, dates, reference data, permissions and page
layout. Most of it is not standard Rails, and CLAUDE.md only covers the parts every session
needs. Before writing app code, read the reference file for what you're writing, open the
existing file it names, and copy that. Don't write a pattern from memory.

## Which reference to read

| You're writing | Read |
|---|---|
| A model, a migration that adds columns, a concern, a job, `config/recurring.yml` | `references/models.md` |
| A controller, an action, a route, a permission check, a reference-data type | `references/controllers.md` |
| A view, a partial, a button, a left nav link, CSS, page width | `references/views.md` |

A change usually touches all three (a new field: migration, model, permitted params, form, show
page). Read each one the change touches.

## Rules for every change

1. **Spec first.** Red → Green → Refactor: write or change the failing spec before the code.
   Model and service specs use the four sections from CLAUDE.md; feature specs use the named
   personas. test-case-design has the full test list when the change is a feature.
2. **Look-ups.** `.friendly.find` when the model has friendly_id (`friendly_id ...` in the
   model, or `include Dossier::NamedReferenceData`); otherwise `.find`. Engagement, Assignment,
   Achievement, Contribution, Credential, CV Variant, Comment and Contact have no slug and use
   `.find`. A soft-deletable model is found with `.kept` in lists, `.discarded.find` for restore.
3. **Permissions in the action.** Every action that writes builds
   `Policy.new(current_user, record_or_app_symbol)` and checks `can_create?` / `can_update?` /
   `can_delete?` before writing; on failure it redirects with `alert: "Not authorised."`, never
   raises. Public reads are opted in with `allow_unauthenticated_access only: %i[...]`.
4. **Feedback through Toastable.** `toast_created`, `toast_updated(previous_label:)`,
   `toast_deleted`, `toast_error`; the model defines `to_toast_label`. No ad hoc `flash[:notice]`.
5. **Labels.** Buttons and nav links in title case, every word ("Write A Recipe", "Add An
   Industry"). A button back to an index or parent page says plain `Back`. New-thing verbs:
   Write for long-form content (Blog Post, Recipe), Create for entities, Add for reference data;
   where an app's existing links differ, match the neighbours in that section.
6. **Files.** A new `.rb` file starts with a `# path/to/file.rb` comment. A new `.html.erb` file
   does not (it breaks ERB highlighting in VS Code). CSS goes in
   `app/assets/stylesheets/application.css` only.
7. **Left nav.** A new page gets a link in `app/views/layouts/_left_nav.html.erb` in the right
   `.left-nav-h3` group, and its controller includes `Navigable` (outside `dossier/`, add it to
   `left_nav_section_for` in `app/controllers/concerns/navigable.rb`, or the left nav shows the
   wrong app).
8. **Reference data.** Inside Dossier, subclass `Dossier::ReferenceDataController`. In
   Occasions, Chronicle and Cookbook, follow that app's own controllers (e.g.
   `app/controllers/cuisines_controller.rb`). In a new app, never subclass the Dossier one: it
   looks up Dossier Assignments and renders Dossier partials. The first new app with reference
   data extracts an app-neutral base, planned in its feature doc.

## When a reference is wrong

The references name real files. If one no longer exists or doesn't match the code, trust the
code, say so to the user, and run `bash .claude/skills/rails-conventions/scripts/check_refs.sh`
to list every stale name. A PR that renames or removes a file this skill names updates the
skill in the same PR (ship-block step 4b checks this).

## Out of scope

- Migrations' database details (structure.sql, collations, data migrations, PROD safety): the
  database-changes skill, when it exists. Until then, copy the nearest existing migration.
- Hotwire/Stimulus beyond the existing controllers in `app/javascript/controllers/`.
- Test design (test-case-design) and feature planning (feature-plan).
