> **How to use this doc:** answer under OPEN QUESTIONS. ⭐ = needed before Block 1 (all answered 2026-12-19). A blank `A:` means "take the Default".

> **Plan, 2026-12-19.** Blocks 0–6 are done (PRs #180–#183, #185–#187, 2026-12-20); the ToDo import ran on development the same day (Snag #1–#112); what's left is Phase 2. Block 0 (scaffold and landing page) was PR #180. This revision merges Nik's
> ideas of 2026-12-19 (who reports, where from, the fields, visibility, update, no delete) into the plan;
> each is marked "(Nik, 2026-12-19)". Everything marked "Proposal:" is Claude's suggestion. Until Snag
> holds them, defects stay in `templates/Defect_-_TEMPLATE.md`, `docs/defect-log.md` and the `*_ToDos.md` files.

# TASK
* Plan the development of **Snag**, a defect tracker app, integrated into BergstromDomain: site users report what's wrong, and the site's admins triage and fix it.
* The app should be named **Snag** and added to 'TopNav >> Personal Apps', sorted alphabetically among existing apps.
* **Technical name:** `Snag` (commit prefix), `snag` (enum key), `/snag` (route); see Q-S1.
* **Category:** Personal (Nik, 2026-12-17, Q-B13 of `archive/Change_-_Personal_andProfessional_apps.md`). In the Personal Apps menu, light theme.
* **Tag line:** Report what's wrong with the site and follow it to a fix. (Nik, 2026-12-18)
* **Landing page image:** `docs/design/landing-pages/Snag_Landingpage_Wide.png` (Nik, 2026-12-18: a friendly cartoon bug found, reported and fixed on a browser window; prompt in `App_Landing_Page_Prompts.md`).
* Outline the main development blocks for the app before writing any code.
* **Confirmation gate:** before starting a new development block, summarise what you know so far (decisions made, assumptions carried forward) and ask me to confirm and/or answer any open design questions before progressing. Do not skip ahead to implementation on an unconfirmed block.
* Follow existing project conventions without restating them here: TDD (Red → Green → Refactor), the four-section spec structure (Happy / Negative / Alternative / Edge), the `<App>: <type>: <description>` commit format, and the bundler-audit → brakeman → rubocop → rspec pre-push chain. Flag it explicitly if this app needs an exception to any of these.
---

# APP DESCRIPTION
Snag is where people tell Nik what's wrong with the site, or what they'd like it to do, and follow
their report until it's done.

**Who reports (Nik, 2026-12-19).** Only signed-in users can report a snag. Two exceptions:
* **Claude Code, from the terminal.** While the site is being built, every ToDo and review finding that
  today lives in a `*_ToDos.md` file goes into Snag too, so it is tracked in one place. Proposal: a rake
  task that Claude (or Nik) runs as an operator, not a page; see Block 6 and Q-B4, Q-B5.
* **A simplified report while creating an account** (e.g. "I couldn't sign up because…"). Parked for
  Phase 2 (see DEFERRED).

**Where to report from (Nik, 2026-12-19).**
* From Snag itself: "Report A Snag" in Snag's left nav and on its landing page.
* From a link on the home page.
* Nik's question: wouldn't a "Report a bug" button on every page be messy? Proposal (Q-B1): not a
  button, but one small "Report A Snag" text link in the global footer (`app/views/layouts/_footer.html.erb`),
  which is already on every page and holds the site's small print (version, deploy date). It opens the
  report form with the page and its app filled in, so the reporter doesn't have to say where they were.
  The page itself stays uncluttered.

**What a report holds (Nik, 2026-12-19; see DATA MODEL).** Summary, Description (with basic
formatting), App (every app plus Core), Screenshot, Type (Bug / New Feature / Other); the system adds the
Reporter, the date and time, and Status (New). Only admins see and set Priority. The reporter and the
admins can comment on it, like comments in Chronicle and Cookbook, but no one else sees them.

**Who sees what (Nik, 2026-12-19).** A user sees only the snags they reported ("My Snags"). Other users
never see anyone else's snags, open or closed. Admin and Sys Admin see every snag in one list, which
they can sort and filter.

**Changing a report (Nik, 2026-12-19).** The reporter can change the fields they entered (Summary,
Description, App, Type, Screenshot; when: Q-P1). Admin and Sys Admin can change everything except the
Reporter and the date and time, which the system records.

**Deleting (Nik, 2026-12-19).** Nothing is deleted: a snag that isn't going to be fixed is closed with a
status (Q-D4), so the history and any metrics stay complete.

**Later (from the 2026-12-16 draft).** The same list can hold manual-testing findings (now
`docs/UAT_Results.md` and `docs/test-results/<app>/round-N.md`) and the subagents' review findings (now
the `*_ToDos.md` files), and feed the DORA metrics plan (`future/BergstromDomain_Feature_DORA_Metrics.md`).

---

# DESIGN GUIDELINES
- Use the existing Authentication and Authorisation model (global roles: Visitor, App User, Content Creator, Admin, System Admin).
- **Departure from the Data Classification model:** a snag is never public or shared with contacts. Only its reporter and the admins see it (Nik, 2026-12-19), so Snag has no `classification` column; `Policy#can_read?` for a Snag is "reporter, Admin or Sys Admin".
- The app should have its own landing page, consistent with other apps' landing pages.
- The app should have a left nav bar, consistent with other apps (see Left Navbar block).
- Follow the established design system: the app's Category theme (Personal: light, daylight and dusk blue, pill buttons, rounded headings; Professional: dark, graphite and teal, square buttons), all colours as tokens in `application.css`, Lucide icons, `.show-panel` / `.resource-form` conventions — flag if this app needs a deliberate departure.
- Buttons: use the existing `.btn`/`.btn-primary`/`.btn-secondary`/`.btn-danger`/`.btn-primary-action` classes — coloured per role (primary, secondary, Delete) and per theme, every colour a token; see rails-conventions `references/views.md`, Buttons. Button text is always title case (every word capitalised, no exceptions for minor words). A button that navigates back to an index/parent page is labelled plain `Back`, not `Back to X`. See rails-conventions' `references/views.md`, Buttons.
- All CSS lives in `app/assets/stylesheets/application.css` — it's the only stylesheet actually served (see rails-conventions' `references/views.md`, Stylesheets, before touching anything under `base/`/`layouts/`/`components/`).
- Page sizing: classify each of the app's resources as "normal" data (gets full-width New/Show/Edit pages) or "reference" data (gets narrow, centered New/Show/Edit pages, at the same width as its New/Edit form). New/Edit forms default narrow (`.resource-form` alone) — add `.resource-form--wide` for a normal-data resource. Show pages default full width (no wrapper) — wrap a reference-data resource's `.show-panel`s in `.page-content--half`. See rails-conventions' `references/views.md`, Page sizing.
- Use the existing global Toast component for Create/Update/Delete/Publish feedback (`Toastable` concern in `app/controllers/concerns/toastable.rb`, `shared/_toast` partial) — don't invent ad hoc flash messages. See the Toasts development block below.
- Pick one Lucide icon for the app itself (distinct from any per-item/taxonomy icons) — validate it exists in the installed `lucide-rails` set before committing to it. This app icon is what the Left Navbar's landing-page link and any future App Settings entry (see the User Settings feature) use; a mismatched or invalid icon name silently fails to render rather than raising. (Potential future improvement: derive this icon from the app's own landing-page image instead of picking one by hand.)
- **App icon:** `bug` (Q-S2). Left nav icons checked free on 2026-12-19: `circle-plus` (Report A Snag), `inbox` (My Snags), `clipboard-list` (All Snags). `list-filter` is already used three times in the left nav, so the filter panel keeps its usual icon.
- **Page sizing:** a Snag is normal data: full-width New/Show/Edit (`.resource-form--wide`). Snag has no reference data in the first version (App, Type, Status and Priority are fixed lists in code).
- **Verb:** "Report" for a new snag ("Report A Snag"), not Write/Create/Add: reporting is what the user does (see Q-B2).

---

# PERMISSIONS MATRIX
*(Proposal from Nik's rules of 2026-12-19. "Own" = a snag the user reported. Persona view in TEST DESIGN, Block 1.)*

| Action | Visitor | App User | Content Creator | Admin | Sys Admin |
|---|---|---|---|---|---|
| View the landing page (Q-S3) | ✔ | ✔ | ✔ | ✔ | ✔ |
| Report a snag | ✘ (sign in) | ✔ | ✔ | ✔ | ✔ |
| My Snags: list own snags | ✘ | ✔ | ✔ | ✔ | ✔ |
| Show a snag | ✘ | own | own | ✔ | ✔ |
| Edit Summary, Description, App, Type, Screenshot | ✘ | own, while New (Q-P1) | own, while New (Q-P1) | ✔ | ✔ |
| See and set Priority | ✘ | ✘ | ✘ | ✔ | ✔ |
| Change Status, Fixed In | ✘ | ✘ | ✘ | ✔ | ✔ |
| Change Reporter, Reported At | ✘ | ✘ | ✘ | ✘ | ✘ |
| Comment on a snag | ✘ | own | own | ✔ | ✔ |
| All Snags: every snag, sort and filter | ✘ | ✘ | ✘ | ✔ | ✔ |
| Delete a snag | ✘ | ✘ | ✘ | ✘ | ✘ |
| Report from the terminal (rake task) | operator only: no web persona (Block 6) | | | | |

* **Policy change (Block 1, recorded in `Snag_ToDos.md`):** today `Policy#can_create?` lets only Content
  Creators and above create (`app/models/policy.rb:41-49`). Snag needs "any signed-in user" for `:snag`
  and `Snag`; `AppPermission` can still take it away from one user.
* `Policy#can_read?` / `can_update?` for a `Snag`: the reporter or an admin; there is no classification.
  A user who isn't the reporter gets a 404: the snag is looked up among their own (Q-P2).
* Pat Pending and Sue Suspended: planned ✘ everywhere a sign-in is needed. Today sign-in doesn't check
  `User#status` (a site-wide gap, see CLAUDE.md), so they'd be treated like Uno User until that is fixed.
* Comments reuse `CommentsController`, which already checks `Policy#can_read?` on the commented record
  (`app/controllers/comments_controller.rb:8`), so only the reporter and admins can comment.

---

# DATA MODEL
*(Proposal; settle before Block 1.)*

**Snag** (`snags`), normal data, no soft delete (nothing is deleted):

| Field | Column | Rules | Who sets it |
|---|---|---|---|
| Summary | `summary` string | required, one line, max 120 characters | reporter, admin |
| Description | `has_rich_text :description` (ActionText, as Comments; Q-D1) | required; bold, bullets, links; screenshots pasted in (Q-D2) | reporter, admin |
| App | `app` string | required; an `AppCatalog` key (`blog_posts`, `recipes`, `docket`, `dossier`, `event_tracker`, `snag`) or `core` (home page, sign-in and sign-up, About and Contact, Settings, User Guide, admin pages) | reporter (pre-filled from the page), admin |
| Page | `page_url` string | optional; the path the report came from (footer link) | system |
| Type | `kind` enum: `bug`, `new_feature`, `other` | required, default `bug`. (Not `type`: Rails keeps that column name for inheritance) | reporter, admin |
| Status | `status` enum: `new`, `in_progress`, `blocked`, `done`, `wont_do` (Q-D4) | required, default `new` | admin |
| Priority | `priority` enum: `critical`, `high`, `medium`, `low` (Q-D3) | required, default `medium`, never blank (NOT NULL); hidden from the reporter | system (default), admin |
| Reporter | `user_id` → users | required; the signed-in user | system |
| Reported at | `created_at` | required | system |
| Source | `source` enum: `user`, `claude_code` (later `manual_test`, `review`) | required, default `user` | system |
| Fixed in | `fixed_in` string | optional; a PR number or link | admin |

* Look-ups (Q-P2): a reporter's snags are found among their own (`current_user.snags.find`, so another
  user's snag is a 404); admins find any snag (`Snag.find`). No friendly_id.
* `include Commentable` (comments between reporter and admins). `CommentsController#set_commentable` finds
  the record with `friendly.find`, and a Snag has no slug: Block 4 lets it find a Snag by id.
* A snag is shown as **#42** (its id) in lists, toasts and titles. `to_toast_label`: `"Snag #42"`.
* Indexes: `user_id`, `status`, `app`; `priority` for the admin list.
* No `classification` (see DESIGN GUIDELINES) and no `deleted_at`.

---

# DEVELOPMENT BLOCKS
## Block 0: App scaffold (done)
* As for every app (new-app-scaffold `references/block0-checklist.md`); no models.

**Done 2026-12-19 (PR #180).** Decisions confirmed at the Block 0 gate:
* Names (Q-S1 Option A): brand, commit prefix `Snag`, enum key `snag`, route `/snag`.
* Icon (Q-S2): `bug`. Landing page public (Q-S3 Option A).
* Category Personal, tag line "Report what's wrong with the site and follow it to a fix." in `AppCatalog`.
* Hero image: `Snag_Landingpage_Wide.png` copied to `app/assets/images/snag-hero.png`.
* Left nav: Views (Snag) and Documentation only; no Actions until Block 1 has pages.
* About cards ("Spotted Something Wrong?", "Follow It To A Fix", "A Better Site For Everyone") are a first draft for Nik to edit.
* Not in `UserAppSetting::LIVE_APPS` until Snag has a setting of its own.

## Block 1: Report a snag (`Snag: feat:`)
* `Snag` model and migration (DATA MODEL), the Policy change for `:snag` (App User and above may create),
  `SnagsController#new/create`.
* Form: Summary, Description (Trix), App (dropdown, the reporter's choice), Type. Status, Reporter and
  date are set by the system and not on the form. Button **Report A Snag**; toast "Snag #42 has been
  successfully reported" (a new `toast_reported`, worded like the other Toastable messages).
* After reporting: the snag's Show page (Summary, Description, App, Type, Status, Reported at).
* Entry points: Snag's left nav ACTIONS › Report A Snag (signed in), and a button on the landing page
  (signed in; Gary sees "Sign in to report a snag").

**Done 2026-12-19 (PR #181).** Built on `feature/snag-report`:
* `snags` table (migration `20261218231138`), `Snag` model with `has_rich_text :description`; enums use
  prefixes (`status_new?`, `priority_medium?`, `source_user?`) because `new` and `user` clash with Rails
  methods. A user can't be removed while they have snags (`restrict`).
* Routes `/snag/snags/new`, `/snag/snags/:id` (`new_snag_snag_path`, `snag_snag_path`); `SnagsController`
  looks a user's snags up among their own (404 otherwise), admins any.
* `Policy`: a Snag is read by its reporter and admins; any signed-in user may create in Snag (a Snag
  AppPermission can still revoke it; Sys Admin bypasses it).
* Landing page: "Report A Snag" button (signed in) or "Sign In To Report A Snag" (Gary); left nav ACTIONS ›
  New › Report A Snag.
* Review fixes: `Policy#can_update?` for a Snag is admins, or the reporter while New; `can_delete?` is false
  for everyone. Reject (System Admin) refuses a user who has reported snags and asks to suspend them; the
  rejection email now takes the address and name, so it is sent after the user is removed (a defect from
  before Snag, in `docs/defect-log.md`).

## Block 2: My Snags (`Snag: feat:`)
* `/snag/snags/mine` (Proposal): the signed-in user's own snags, newest first, with Status; empty state.
* Show page for the reporter: no Priority, no Fixed In. Someone else's snag: 404 (Q-P2).
* Edit own snag (Summary, Description, App, Type) while it's New (Q-P1); after that the Edit button is
  gone and the reporter comments instead; toast "Snag #42 updated".

**Done 2026-12-19 (PR #182).** Built on `feature/snag-my-snags` (Nik agreed the test design's proposals, "Build"):
* Routes `/snag/snags/mine` (`mine_snag_snags_path`), `/snag/snags/:id/edit` and `PATCH /snag/snags/:id`;
  `/snag/snags` stays free for All Snags.
* My Snags: #, Summary, App, Type, Status, Reported; newest first (`Snag.newest_first`, the number breaks
  ties); empty state with Report A Snag; left nav VIEWS › My Snags (`inbox`) for signed-in users.
* Edit shares the Report form (`snags/_form`); button Update Snag ("Updating…"); toast
  "Snag #42 has been successfully updated" (Toastable's `toast_updated`). Admins use the same Edit on any
  snag, any status, until Block 3 adds their fields.
* A reporter's snag that isn't New: no Edit button, "You can change a snag only while it's New."; the Edit
  URL redirects to the snag with "Not authorised.". Back on a snag goes to My Snags.
* `Snag#status_label` spells Won't Do with its apostrophe (it showed "Wont Do" before).

## Block 3: All Snags, for admins (`Snag: feat:`)
* `/snag/snags`: every snag, sortable by date, status, priority, app; filtered by status, app, type,
  priority, reporter (the site's existing Filter pattern).
* Admin edit: everything except Reporter and Reported at, including Status, Priority, Fixed In.
* Priority shown only in admin views.
* **Blocks 1–3 make a usable first version (MVP).**

**Done 2026-12-19 (PR #183).** Built on `feature/snag-all-snags` (Nik agreed the test design's proposals, "Build"):
* `/snag/snags` (`snags#index`), admins and sys admins only; anyone else is sent to My Snags with "Not
  authorised.". Left nav VIEWS › All Snags (`clipboard-list`) for admins.
* Columns #, Summary, App, Type, Status, Priority, Reporter, Reported. Filters (Basic only, no SQL tab):
  Status (starts at Open = New, In Progress, Blocked; All Statuses; each status), App, Type, Priority,
  Reporter (people who have reported). Sort by #, App, Status (workflow order), Priority (Critical first),
  Reported; newest first by default (`Snag.filtered`, `Snag.sorted_by`). Unknown values are ignored.
* Admin form adds Status, Priority and Fixed In (optional, max 100, stripped); the server takes them only
  from admins. Admins see Fixed In on the snag's page; Back goes to All Snags for admins.
* Status and Priority enums validate, so a bad value is a form error, not a server error.

## Block 4: Comments (`Snag: feat:`)
* Reuse `Comment` / `Commentable` and `comments/_form` (Trix): the reporter and admins talk on the snag.
* `CommentsController`: find a Snag by id; Policy refuses everyone else.

**Done 2026-12-20 (PR #185).** Built on `feature/snag-comments` (Nik agreed the test design, "Build"; Q-B7 Option B):
* `snags.comments_count` (migration; `Comment`'s counter cache); `Snag` includes `Commentable`.
* Route `POST /snag/snags/:snag_id/comments`; `resolve("Snag")` so `redirect_to snag` reaches the snag's
  page; the comment form builds a Snag's URL itself (`[:snag, snag, :comments]`).
* `CommentsController`: someone else's snag is a 404 (looked up among the user's own; admins any); no
  comment on a snag is deleted, not even by an admin (Q-B7); a reply's parent must be on the same record,
  else 404 (for Blog Posts and Recipes too).
* The comments panel under the snag's details; the locked note adds "Add a comment below instead."; the
  shared panel loads comment bodies with the comments (an N+1 on every commentable, found here).
* Review round 1: editing or deleting someone else's snag comment is a 404 too (a redirect to the snag
  would show it exists); a reply to a deleted comment says so; no comment param is a 400; comment submit
  buttons have test ids (`comment-submit-<parent|top>`, `comment-update-<id>`).

## Block 5: Report from anywhere (`Main: feat:` for the footer, `Snag: feat:` for the form)
* Footer link "Report A Snag" on every page (Q-B1), signed-in users only; it passes the current path,
  and the form pre-selects the App from the page's section (`Navigable`'s `left_nav_section`, mapped to an
  `AppCatalog` key; Core when it isn't an app page).
* A link on the home page (with home page Block 3).

**Done 2026-12-20 (PR #186).** Built on `feature/snag-report-anywhere` (Nik agreed the test design, "Build"):
* `Snag.app_for_path`: the path's route → controller → app (`APP_FOR_PAGE`, `APP_FOR_CONTROLLER`,
  `dossier/*`); Core otherwise. `Snag.local_path` + `normalizes :page_url`: a path on this site only, no
  query string or fragment, max 500 (`PAGE_URL_MAX_LENGTH`).
* `SnagsController#new` reads `from`, chooses the App, keeps the page (hidden field; "Reported from" under
  the App); `page_url` is permitted on create only. The snag's page shows Page as a link, or "—".
* Footer: `FooterHelper#show_snag_report_link?` (signed in, Policy `can_create?` on `:snag`, not on the
  report form) and `snag_report_link_path`; the link sits at the end of the Version/Deployed row.
* Found in the build: the form's hidden field shows the value as given, not the normalized one, so `new`
  cleans `from` itself before building the snag.
* The home page link waits for home page Block 3.
* Review round 1: the snag's page links Page only if it is still a local path (`Snag.local_path` in the
  view); specs for every landing page and an app table that names only routed controllers.

## Block 6: Snags from Claude Code and the ToDo files (`Snag: feat:`)
* **Change (Nik, 2026-12-20, from manual testing of Block 5; `tmp/screenshots/DescriptionField.png`):** the
  Description box is still not obvious as the place to type. Give the editor a visible border and a white
  background. Found with it: the toolbar shows as plain text buttons ("Bold", "Italic"…) instead of icons,
  because the Snag form never loads Trix's stylesheet (`stylesheet_link_tag "actiontext"`, which
  `comments/_form.html.erb` loads through `content_for :head`). Load it on the Snag form (or once in the
  layout for every Trix editor), then style `.snag-description trix-editor` (border, white background,
  padding) in `application.css`. Spec: the form page links the actiontext stylesheet. Check the edit form,
  the comment box under a snag, and dark mode.
* A rake task, e.g. `bin/rails "snag:report[Summary,App,Type]"` with the description from a file, for
  Claude Code in the terminal, with `source: claude_code` (Q-B4, Q-B5).
* An import of today's `docs/context-prompts/active/*_ToDos.md` lines (one snag per `- [ ]` line), run
  through the data-import skill: dry run, Nik's OK, then apply.

**Done 2026-12-20 (PR #187).** Built on `feature/snag-claude-code-todos` (Nik: "build with the suggestions for B4,5,6"):
* Description box: the Snag form loads `actiontext` CSS (`content_for :head`, as comments do); the editor
  has `.form-control`'s surface, border, radius and focus ring.
* `SnagReportService` + `snag:report[SUMMARY,APP,KIND] DESCRIPTION_FILE=path` (REPORTER_EMAIL optional;
  reporter = first System Admin); a problem aborts with the reason, nothing saved.
* `SnagTodoImportService` + `snag:import_todos` (DRY_RUN=1 plans; OUT= writes plan.json / log.json; FILES=
  other files). New Source `todo_file` (string enum, no migration). A dry run on 2026-12-20 planned 108
  creates, none refused: Core 73, Snag 19, Chronicle 7, Occasions 6, Docket 3; Medium 67, Low 39, High 2.
* The real import on development follows the data-import skill after the merge; production is Nik's.
* **Imported on development 2026-12-20** (data-import skill, Nik's OK): 112 open items became Snag #1–#112
  (core 73, snag 23, blog_posts 7, event_tracker 6, docket 3); the verifier first caught a summary cut at
  "e.g." (fixed before the apply). A second dry run plans 0 creates. Production is Nik's, after go-live.

## Left Navbar
* **VIEWS:** Snag (landing page, `bug`); My Snags (`inbox`, signed in); All Snags (`clipboard-list`,
  Admin and Sys Admin).
* **ACTIONS** (signed in): Report A Snag (`circle-plus`).
* **DOCUMENTATION:** How To (Snag's guide pages, else the User Guide link), as today.

## Toasts
* Report: "Snag #42 has been successfully reported". Edit: "Snag #42 updated". Status change by an admin: "Snag #42 updated"
  (Proposal: the reporter sees the new status on My Snags; no email until Phase 2).

---

# DEFINITION OF DONE (per block)
* For a brand-new app's first block: confirm the app's name exists in `AppPermission`'s
  `app_name` enum and in `.githooks/commit-msg`'s `APPS` list/`.gitmessage` (some, like
  Recipes/Photo_Album, are already reserved — others, like a new app not yet stubbed
  anywhere, are not). Add whichever is missing before the first commit needs it.
* Spec covers Happy / Negative / Alternative / Edge cases
* Red → Green → Refactor followed; full suite green, coverage not regressed
* RuboCop and Brakeman clean; bundler-audit clean
* Commit(s) follow `<App>: <type>: <description>` format
* Permissions Matrix respected and covered by tests for each role
* Toasts fire via `Toastable`/`to_toast_label` for Create/Update/Delete/Publish, per the Toasts block — no ad hoc `notice:`/`alert:` left behind
* Confirmed with me before moving to the next block

---

# DEFERRED / PHASE 2
* A simplified report while creating an account, before the user can sign in (Nik, 2026-12-19).
* Email the reporter when the status changes (waits for the production mail provider).
* Status history on each snag (who changed what, when).
* Manual-testing rounds and subagent review findings as sources (`manual_test`, `review`), and
  ship-block writing its not-fixed findings straight into Snag instead of `*_ToDos.md`.
* Metrics: open snags per app, time to fix, change failure rate (DORA Metrics plan).
* Public roadmap, voting, a GitHub issues sync.

# TEST DESIGN

## Block 1: Report a snag

### Scope
Resource: Snag. Actions in this block: **Create** (new, create) and **Show** (the page you land on after
reporting). Not in this block: List (My Snags is Block 2, All Snags Block 3), Edit (Blocks 2 and 3),
Delete (never: no route, so nothing to test beyond "no Delete button", E9). States: Status starts New,
Priority starts Medium. Also: the Policy change (any signed-in user may create in Snag) and image upload
in the Description (Q-D2).

### Persona × action matrix
| Action | Gary | Uno / Ulrika | Charlie / Chris / Curtis | Adam | Sam |
|---|---|---|---|---|---|
| See "Report A Snag" (landing page button, left nav ACTIONS) | not shown; "Sign in to report a snag" | ✔ | ✔ | ✔ | ✔ |
| New / Create | redirected to sign in | ✔ (own) | ✔ (own) | ✔ (own) | ✔ (own) |
| Create with a Snag AppPermission revoking create | — | Not authorised | Not authorised | Not authorised | ✔ (Sam bypasses AppPermission) |
| Show own snag | — | ✔, no Priority | ✔, no Priority | ✔, with Priority | ✔, with Priority |
| Show someone else's snag | redirected to sign in | 404 | 404 | ✔ | ✔ |

### Happy Path
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| H1 | Reports a snag and lands on its page with a toast | Uno | — | Snag › Report A Snag › Summary, Description, App "Cookbook", Type Bug › Report A Snag | Show page: Summary, Description, App Cookbook, Type Bug, Status New, Reported by Uno, date; toast "Snag #N reported" | feature js (Trix) · spec/features/snag/report_snag_spec.rb |
| H2 | Sets the system fields on a new snag | — | — | build with summary, description, app | status new, priority medium, kind bug, source user | model · spec/models/snag_spec.rb |
| H3 | Lets any signed-in user create in Snag | Uno, Charlie, Adam, Sam | — | `Policy.new(user, :snag).can_create?` | true | model · spec/models/policy_spec.rb |
| H4 | Lets the reporter and admins read a snag | Uno (reporter), Adam, Sam | Uno's snag | `can_read?` | true | model · policy_spec |
| H5 | Shows the Report A Snag button on the landing page and in the left nav ACTIONS | Uno | — | visit /snag | button and link to the new page | feature · spec/features/pages/snag_spec.rb |
| H6 | Keeps a screenshot pasted into the Description | Uno | an uploaded image blob | create with the image attached in the Description | Show page renders the image | request · spec/requests/snags_spec.rb |

### Negative Path
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| N1 | Sends Gary to sign in from the New page | Gary | — | GET new | redirected to sign in | request · snags_spec |
| N2 | Doesn't create a snag for Gary | Gary | — | POST create | sign in; Snag.count unchanged | request · snags_spec |
| N3 | Refuses a snag without a Summary, keeping what was typed | Uno | — | submit with Summary blank | form again, "Summary can't be blank", Description kept | feature js · report_snag_spec |
| N4 | Refuses a snag without a Description | — | — | validate | "Description can't be blank" | model · snag_spec |
| N5 | Refuses a Summary over 120 characters | — | — | validate | error on summary | model · snag_spec |
| N6 | Refuses an App that isn't a catalogue app or Core | — | — | app "photo_albums", "nonsense" | invalid | model · snag_spec |
| N7 | Ignores forged Status, Priority, Reporter, Source and Fixed In on create | Uno | Ulrika exists | POST with status done, priority critical, user_id Ulrika, source claude_code, fixed_in "#1" | snag is New, Medium, Uno's, source user, no Fixed In | request · snags_spec |
| N8 | Refuses a user whose Snag AppPermission revokes create | Uno | AppPermission snag can_create false | GET new, POST create | "Not authorised."; nothing created | request · snags_spec |
| N9 | Hides another user's snag (404) | Ulrika | Uno's snag | GET Uno's snag | 404 | request · snags_spec |
| N10 | Sends Gary to sign in from a snag's page | Gary | Uno's snag | GET show | redirected to sign in | request · snags_spec |
| N11 | Doesn't show Gary the Report A Snag button or ACTIONS | Gary | — | visit /snag | "Sign in to report a snag" link; no ACTIONS section | feature · pages/snag_spec |
| N12 | Doesn't show the reporter the Priority | Uno | Uno's snag | visit its page | no Priority | feature · report_snag_spec |
| N13 | Refuses a snag without a Priority, Status, Type or Reporter | — | — | set each to nil | invalid; Priority NOT NULL in the database too | model · snag_spec |
| N14 | Refuses a user who isn't the reporter or an admin in Policy | Ulrika, Charlie, Gary | Uno's snag | `can_read?` | false | model · policy_spec |

### Alternative Paths
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| A1 | Reports from the left nav's Report A Snag link | Charlie | — | any Snag page › left nav › Report A Snag | the New page; report works | feature · report_snag_spec |
| A2 | Reports a New Feature about Core | Uno | — | App "Core (home, sign-in, settings…)", Type New Feature | Show page says Core, New Feature | request · snags_spec |
| A3 | Lets an admin and a sys admin report | Adam, Sam | — | POST create | created, reporter is themselves | request · snags_spec |
| A4 | Shows an admin someone else's snag with its Priority | Adam | Uno's snag | GET show | 200, Priority Medium shown | request · snags_spec |
| A5 | Lets Sam report even with a revoking AppPermission | Sam | AppPermission snag can_create false | POST create | created | request · snags_spec |
| A6 | Ignores another app's AppPermission when Uno reports a snag | Uno | Dossier AppPermission can_create false | `can_create?(:snag)` | still true | model · policy_spec |

### Edge Cases
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| E1 | Accepts a Summary of exactly 120 characters, and strips spaces | — | — | validate; "  Broken link  " | valid; saved as "Broken link" | model · snag_spec |
| E2 | Treats an empty editor (`<div><br></div>`) as no Description | — | — | validate | "Description can't be blank" | model · snag_spec |
| E3 | Doesn't run a script typed into the Description | Uno | — | create with `<script>` in the body | page shows no script tag | request · snags_spec |
| E4 | Lists every catalogue app plus Core in the App dropdown, in brand order with Core last | Uno | — | GET new | options Chronicle, Cookbook, Docket, Dossier, Occasions, Snag, Core | request · snags_spec |
| E5 | Keeps Swedish letters in the Summary | Uno | — | "Åäö fel på sidan" | shown as typed | model · snag_spec |
| E6 | Names the snag "Snag #id" in toasts | — | — | `to_toast_label` | "Snag #42" | model · snag_spec |
| E7 | Refuses an unknown Type, Status or Priority value | — | — | assign "urgent" | ArgumentError or invalid | model · snag_spec |
| E8 | Doesn't create twice on a double submit | Uno | — | the button disables on submit (`data-turbo-submits-with`) | one snag | feature js · report_snag_spec |
| E9 | Shows no Delete button and has no delete route | Adam | Uno's snag | visit its page; `snag_path` DELETE | no button; routing error | feature + routing · report_snag_spec |

**Totals:** Happy 6 · Negative 14 · Alternative 6 · Edge 9 = **35**.

### Review (Nik, 2026-12-19)
* Agreed: H6, E2/E3, E4, E8, E9, the routes, and leaving Pat and Sue out.
* N7: the form only exists for creating; Reporter, date and time, and Status (New) are set by the
  system and are not on the form. N7 stays: it proves a hand-made request that adds those fields is
  ignored, which the form alone can't show.

### Assumptions and open questions
- Pat Pending and Sue Suspended aren't in the matrix: sign-in doesn't check `User#status` today (a
  site-wide gap), so they'd behave like Uno. Not a Snag test.
- Toast wording "Snag #N reported" uses `toast_created`'s existing pattern if it allows the verb; if not,
  the nearest existing Toastable call, and the test follows the code.
- Image upload (H6) is a request spec: Trix's attach button needs a real file dialog, which Capybara
  can't drive reliably. The feature spec only checks the editor has its attach button.
- Routes (Proposal): `/snag/snags/new`, `/snag/snags/:id` (no slug). My Snags and All Snags come later.

## Block 2: My Snags and editing your own

### Scope
Resource: Snag. Actions in this block: **List** (My Snags: the signed-in user's own snags) and **Edit**
(edit, update: Summary, Description, App, Type). Show changes: an Edit button when the user may edit, and
Back goes to My Snags. Not in this block: All Snags and the admin fields (Status, Priority, Fixed In: Block
3), Comments (Block 4), Create (Block 1, unchanged), Delete (never). States: Status New (the reporter may
edit) and every other status (the reporter may not). `Policy#can_update?` for a Snag already says "admins
any time, the reporter only while New" (Block 1), so its Policy examples exist; this block only uses it.

**Proposals in this design** (say if any is wrong):
* Routes: `/snag/snags/mine` (My Snags, `mine_snag_snags_path`), `/snag/snags/:id/edit` and `PATCH
  /snag/snags/:id`. `/snag/snags` itself stays free for All Snags in Block 3.
* My Snags columns: **#**, **Summary** (links to the snag), **App**, **Type**, **Status**, **Reported**
  (date); newest first. No Priority. An admin's My Snags shows only their own snags too: everyone's is All
  Snags (Block 3).
* Empty state: "You haven't reported any snags yet." with a Report A Snag button.
* Edit uses the Report form's fields (one `_form` partial); its button is **Update Snag** (as Update
  Recipe), disabled while saving ("Updating…"). Toast: Toastable's `toast_updated`, so the words are
  "Snag #42 has been successfully updated", like every other edit on the site (the plan's "Snag #42
  updated" was a shorthand).
* Admins can already use this Edit on anyone's snag at any status (the Policy allows it); Block 3 adds
  Status, Priority and Fixed In to their form.
* When the reporter's snag is no longer New, its page has no Edit button and says "You can change a snag
  only while it's New." Opening the Edit URL anyway: back to the snag's page with "Not authorised.".
* A Snag AppPermission still only affects reporting (create), not editing your own: the Policy's Snag line
  comes before the AppPermission check today.

### Persona × action matrix
| Action | Gary | Uno (reporter) | Ulrika, Charlie (not the reporter) | Adam | Sam |
|---|---|---|---|---|---|
| My Snags (link in left nav VIEWS) | link not shown; URL → sign in | ✔ own only | ✔ own only | ✔ own only | ✔ own only |
| Edit / Update Uno's New snag | sign in | ✔ | 404 | ✔ | ✔ |
| Edit / Update Uno's In Progress snag | sign in | "Not authorised.", unchanged | 404 | ✔ | ✔ |
| Edit button on Uno's snag page | — | ✔ while New; then not shown, with the note | 404 | ✔ | ✔ |

### Happy Path
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| H1 | Lists the user's own snags, newest first, with their App, Type, Status and date | Uno | 2 of Uno's snags, a day apart | left nav › My Snags | both rows, the newer first; #, Summary link, App, Type, Status, Reported | feature · spec/features/snag/my_snags_spec.rb |
| H2 | Edits their own New snag and lands on its page with a toast | Uno | Uno's New snag | its page › Edit › change Summary, Description, App, Type › Update Snag | the snag's page shows the new values; toast "Snag #N has been successfully updated" | feature js (Trix) · spec/features/snag/edit_snag_spec.rb |
| H3 | Shows the Edit button on the reporter's New snag | Uno | Uno's New snag | visit its page | Edit button to the Edit page | feature · edit_snag_spec |
| H4 | Updates the four fields the reporter may change | Uno | Uno's New snag | PATCH summary, description, app, kind | saved; redirect to its page | request · spec/requests/snags_spec.rb |

### Negative Path
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| N1 | Sends Gary to sign in from My Snags | Gary | — | GET mine | redirected to sign in | request · snags_spec |
| N2 | Sends Gary to sign in from Edit, and doesn't update | Gary | Uno's snag | GET edit; PATCH | sign in; snag unchanged | request · snags_spec |
| N3 | Hides another user's snag from Edit and Update (404) | Ulrika | Uno's New snag | GET edit; PATCH | 404; snag unchanged | request · snags_spec |
| N4 | Refuses the reporter's Edit page once the snag is In Progress | Uno | Uno's In Progress snag | GET edit | its page, "Not authorised." | request · snags_spec |
| N5 | Refuses the reporter's update once the snag is In Progress (a form opened while it was New) | Uno | Uno's In Progress snag | PATCH | "Not authorised."; snag unchanged | request · snags_spec |
| N6 | Hides the Edit button once the snag isn't New, and says why | Uno | Uno's Done snag | visit its page | no Edit button; "You can change a snag only while it's New." | feature · edit_snag_spec |
| N7 | Leaves other users' snags out of My Snags | Uno | Uno's and Ulrika's snags | visit My Snags | Uno's only | feature · my_snags_spec |
| N8 | Shows an admin only their own snags on My Snags | Adam | Uno's snag, none of Adam's | visit My Snags | empty state; Uno's not listed | feature · my_snags_spec |
| N9 | Refuses an edit with a blank Summary or Description, keeping the form | Uno | Uno's New snag | PATCH each blank | 422, the Edit form, "Summary can't be blank" / "Description can't be blank"; unchanged | request · snags_spec |
| N10 | Ignores forged Status, Priority, Reporter, Source and Fixed In on update | Uno | Ulrika exists | PATCH with status done, priority critical, user_id Ulrika, source claude_code, fixed_in "#1" | still New, Medium, Uno's, source user, no Fixed In | request · snags_spec |
| N11 | Doesn't show Gary the My Snags link | Gary | — | visit /snag | no My Snags link | feature · spec/features/pages/snag_spec.rb |
| N12 | Shows no Priority on My Snags | Uno | Uno's snag, priority high | visit My Snags | no Priority column or value | feature · my_snags_spec |

### Alternative Paths
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| A1 | Opens a snag from My Snags and goes Back to the list | Charlie | Charlie's snag | My Snags › its Summary › Back | the snag's page, then My Snags | feature · my_snags_spec |
| A2 | Lets an admin and a sys admin edit someone else's New snag | Adam, Sam | Uno's New snag | PATCH | saved; Reporter still Uno | request · snags_spec |
| A3 | Lets an admin edit a snag that is In Progress | Adam | Uno's In Progress snag | GET edit; PATCH | 200; saved | request · snags_spec |
| A4 | Leaves the snag as it was when the reporter goes Back from Edit | Uno | Uno's New snag | Edit › change Summary › Back | the snag's page, old Summary | feature · edit_snag_spec |
| A5 | Moves a snag to Core and to New Feature | Uno | Uno's New Cookbook bug | PATCH app core, kind new_feature | its page says Core, New Feature | request · snags_spec |

### Edge Cases
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| E1 | Shows an empty state with Report A Snag when the user has no snags | Uno | none | visit My Snags | "You haven't reported any snags yet."; Report A Snag button | feature · my_snags_spec |
| E2 | Lists snags of every status, Done and Won't Do included | Uno | one snag per status | visit My Snags | 5 rows, each with its Status | request · snags_spec |
| E3 | Orders snags reported at the same moment by number, newest first | — | 2 snags, same created_at | `Snag.newest_first` | higher id first | model · spec/models/snag_spec.rb |
| E4 | Keeps a pasted screenshot when the snag is edited | Uno | Uno's New snag with an image in the Description | PATCH the Summary with the Description as the form sends it | the image is still attached and shown | request · snags_spec |
| E5 | Fills the Edit form with the snag's values, Core selected | Uno | Uno's New snag, app core | GET edit | fields hold the values; Core selected; button "Update Snag" disabled while saving | request · snags_spec |
| E6 | Treats `/snag/snags/mine` as My Snags, not a snag numbered "mine" | Uno | — | GET mine | My Snags page (not a 404) | request · snags_spec |
| E7 | Shows the left nav's My Snags link to every signed-in user | Uno, Adam | — | visit /snag | VIEWS › My Snags | feature · pages/snag_spec |

**Totals:** Happy 4 · Negative 12 · Alternative 5 · Edge 7 = **28**.

### Assumptions
- Pat Pending and Sue Suspended are left out, as in Block 1 (sign-in doesn't check status yet).
- No new Policy examples: `can_update?` for a Snag (reporter while New, admins always, others never) was
  specified and tested in Block 1 (`spec/models/policy_spec.rb`, `#can_update?` › Snag).
- No N+1 guard: My Snags shows no associated records (no Description, no reporter name).

## Block 3: All Snags, for admins

### Scope
Resource: Snag. Actions in this block: **List** (All Snags: every snag, filtered and sorted, admins only)
and **Edit** for admins (the four reporter fields plus **Status**, **Priority** and **Fixed In**). Show
changes: admins see Fixed In; Back goes to All Snags for admins. Not in this block: Comments (Block 4), the
footer link (5), Create (unchanged), Delete (never). `Policy#can_update?` already lets admins edit any snag
at any status (Block 1); All Snags is guarded by "admin or sys admin" (`can_administer?`).

**Proposals in this design** (say if any is wrong):
* Route: `/snag/snags` (`snag_snags_path`, the index). Anyone else gets "Not authorised." and is sent to My
  Snags (Gary to sign in).
* Columns: **#**, **Summary** (link), **App**, **Type**, **Status**, **Priority**, **Reporter**, **Reported**.
* Filters (one row of dropdowns, **Apply Filters** and **Clear Filters**, as Filter Blog Posts' Basic tab;
  no SQL tab): Status, App, Type, Priority, Reporter (people who have reported a snag, by name).
  * **Status starts at "Open"** (New, In Progress and Blocked), so the list is the work still to do;
    "All Statuses" and each single status are in the same dropdown. Clear Filters goes back to Open.
* Sort: click a column heading (▲/▼, as Filter Blog Posts): **#** (= date), **Status** (in workflow order
  New → In Progress → Blocked → Done → Won't Do), **Priority** (Critical → Low, not alphabetical), **App**
  (by name), **Reported**. Default: newest first. Unknown filter or sort values are ignored.
* No paging: the list is small for now (a ToDo if it grows).
* Admin form: the reporter's fields, then **Status**, **Priority** (both dropdowns, never blank) and
  **Fixed In** (optional, a PR number or link, max 100 characters). Reporter and Reported stay off the
  form. A reporter's form never shows the three, and the server ignores them from a reporter.
* Left nav: VIEWS › **All Snags** (`clipboard-list`), admins and sys admins only.
* Empty states: "No snags have been reported yet." / "No snags match these filters."

### Persona × action matrix
| Action | Gary | Uno, Ulrika (app users) | Charlie, Chris, Curtis | Adam | Sam |
|---|---|---|---|---|---|
| All Snags (`/snag/snags`) | sign in | "Not authorised." → My Snags | "Not authorised." → My Snags | ✔ every snag | ✔ every snag |
| All Snags link in left nav | not shown | not shown | not shown | ✔ | ✔ |
| Set Status, Priority, Fixed In | sign in | ignored (own New snag); fields not shown | ignored; fields not shown | ✔ | ✔ |
| Fixed In on the snag's page | — | not shown | not shown | ✔ | ✔ |
| Back on a snag's page | — | My Snags | My Snags | All Snags | All Snags |

### Happy Path
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| H1 | Lists every open snag with its Priority and Reporter, newest first | Adam | Uno's and Charlie's open snags, one Done | left nav › All Snags | the two open ones, newest first, with Priority and Reporter; Done not shown | feature · spec/features/snag/all_snags_spec.rb |
| H2 | Filters by Status, App, Type, Priority and Reporter together | Adam | snags differing in each | choose each filter › Apply Filters | only the snag matching all five | feature · all_snags_spec |
| H3 | Sorts by Priority, Critical first, and back | Adam | Low, Critical, Medium snags | click Priority, then again | Critical, Medium, Low; then Low, Medium, Critical | request · spec/requests/snags_spec.rb |
| H4 | Sets a snag's Status, Priority and Fixed In and lands on its page with a toast | Adam | Uno's New snag | its page › Edit › In Progress, High, "PR #183" › Update Snag | toast "Snag #N has been successfully updated"; page shows In Progress, High, Fixed In PR #183 | feature · spec/features/snag/edit_snag_spec.rb |
| H5 | Saves the admin fields | Sam | Uno's snag | PATCH status done, priority low, fixed_in "#183" | saved; Reporter still Uno | request · snags_spec |

### Negative Path
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| N1 | Sends Gary to sign in from All Snags | Gary | — | GET index | redirected to sign in | request · snags_spec |
| N2 | Refuses All Snags to an app user and a content creator | Uno, Charlie | — | GET index | My Snags, "Not authorised." | request · snags_spec |
| N3 | Hides the All Snags link from everyone but admins | Gary, Uno, Charlie | — | visit /snag | no All Snags link | feature · spec/features/pages/snag_spec.rb |
| N4 | Ignores Status, Priority and Fixed In sent by the reporter | Uno | Uno's New snag | PATCH summary plus status done, priority critical, fixed_in "#1" | Summary saved; still New, Medium, no Fixed In | request · snags_spec |
| N5 | Doesn't show the reporter the Status, Priority or Fixed In fields | Uno | Uno's New snag | GET edit | no such fields | request · snags_spec |
| N6 | Doesn't show the reporter Fixed In on their snag's page | Uno | Uno's Done snag with fixed_in "#183" | visit its page | Status Done shown; no Fixed In | feature · edit_snag_spec |
| N7 | Refuses a Fixed In over 100 characters | — | — | validate | error on fixed_in | model · spec/models/snag_spec.rb |
| N8 | Refuses an unknown Status or Priority from the admin form, with the form again | Adam | Uno's snag | PATCH status "urgent" | 422, "Status is not included in the list"; unchanged | request · snags_spec |
| N9 | Never changes the Reporter or Reported date from the admin form | Adam | Uno's snag | PATCH user_id Ulrika, created_at last year | Reporter Uno, date unchanged | request · snags_spec |

### Alternative Paths
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| A1 | Shows every status when the Status filter is All Statuses | Adam | one snag per status | Status All Statuses › Apply | 5 rows | request · snags_spec |
| A2 | Clear Filters goes back to the open snags, newest first | Adam | open and Done snags | filter by Done › Clear Filters | the open snags only | feature · all_snags_spec |
| A3 | Sorts by Status in workflow order, by App by name, and by Reported oldest first | Adam | mixed snags | sort=status, app, reported asc | New → Won't Do; Chronicle → Snag, Core last; oldest first | request · snags_spec |
| A4 | Goes Back from a snag to All Snags | Adam | Uno's snag | All Snags › its Summary › Back | All Snags | feature · all_snags_spec |
| A5 | Clears Fixed In by saving it empty | Adam | snag with fixed_in "#183" | PATCH fixed_in "" | fixed_in blank, not shown | request · snags_spec |
| A6 | Lets the admin re-open a Done snag, which the reporter may then edit again | Adam, then Uno | Uno's Done snag | Adam sets New; Uno opens Edit | Uno's Edit page opens | request · snags_spec |

### Edge Cases
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| E1 | Shows "No snags have been reported yet." when there are none | Adam | none | visit All Snags | that message; no table | feature · all_snags_spec |
| E2 | Shows "No snags match these filters." when a filter finds nothing | Adam | Uno's Bug | Type New Feature › Apply | that message; filters still show New Feature | feature · all_snags_spec |
| E3 | Ignores unknown filter and sort values | Adam | 2 snags | GET status=urgent, app=nonsense, sort=hack | 200; both open snags, newest first | request · snags_spec |
| E4 | Lists in the Reporter filter only people who have reported, by name | Adam | Uno and Charlie reported; Ulrika didn't | GET index | Reporter options Charlie, Uno (alphabetical by last, first name); no Ulrika | request · snags_spec |
| E5 | Orders by priority and status rank in the database, ties newest first | — | — | `Snag.sorted_by("priority", "asc")` etc. | rank order; ties by number, newest first | model · snag_spec |
| E6 | Strips spaces from Fixed In and keeps it optional | — | — | "  #183  "; "" | "#183"; valid when blank | model · snag_spec |
| E7 | Loads All Snags without N+1 queries (Reporter names) | Adam | several reporters | GET index | no Bullet warning | request · spec/requests/eager_loading_spec.rb |
| E8 | Shows an admin both their own and everyone else's snags | Sam | Sam's and Uno's snags | visit All Snags | both | request · snags_spec |

**Totals:** Happy 5 · Negative 9 · Alternative 6 · Edge 8 = **28**.

### Assumptions
- Pat Pending and Sue Suspended left out, as in Blocks 1 and 2.
- No new Policy examples: admins' `can_update?` on a Snag is already tested; All Snags uses `can_administer?`.
- No email to the reporter when the status changes (Phase 2, DEFERRED); the reporter sees it on My Snags.


## Block 4: Comments

### Scope
Resource: Comment on a Snag (the existing `Comment` / `Commentable`, threads with flat replies, Trix body).
Actions: **Create** (a comment or a reply), **List** (the comments panel on the snag's page), **Edit** (your
own comment), **Delete** (see Q-B7). Who: the snag's reporter and the admins, nobody else. No new page: the
panel goes under the snag's details, as on a Blog Post or Recipe.

**What the build needs** (found reading the code):
* `Comment` keeps a counter (`counter_cache: true`), so `snags` gets `comments_count integer NOT NULL
  DEFAULT 0` (one migration; a constant default, safe on a table with rows).
* Snag's routes live under `/snag` and the landing page is already called `snag`, so Rails' automatic URLs
  for a Snag (`redirect_to @snag`, `[snag, :comments]`) point at the wrong place. Proposal: a `resolve
  "Snag"` route and an explicit comments URL for the form, so `CommentsController` and the shared partials
  work unchanged for Chronicle and Cookbook.

**Proposals in this design** (say if any is wrong):
* **Someone else's snag is a 404 for comments too**, as for the snag itself (Q-P2): `CommentsController`
  looks a Snag up among the user's own (admins: any), so Ulrika can't tell from a refused comment that
  snag #42 exists.
* **Comments stay open on a closed snag** (Done, Won't Do): "it's still broken" belongs there.
* **The reporter's "locked" note** on a snag that isn't New gains "Add a comment below instead."
* **A reply's parent must be on the same snag**: today `resolve_parent` accepts any comment id, so a forged
  reply could hang off a comment on another record. The fix (look the parent up on this record) also
  applies to Blog Posts and Recipes.
* No email when someone comments (Phase 2, with the status emails); no comment count on My Snags or All
  Snags for now.

### Persona × action matrix
| Action | Gary | Uno (reporter) | Ulrika, Charlie (not the reporter) | Adam | Sam |
|---|---|---|---|---|---|
| See the comments on Uno's snag | sign in | ✔ | 404 (the snag's page already is) | ✔ | ✔ |
| Comment or reply on Uno's snag | sign in | ✔ | 404, nothing saved | ✔ | ✔ |
| Edit a comment | sign in | own comment | 404 (review: a redirect to the snag would show it exists) | own comment (admins may by URL, as today) | as Adam |
| Delete a comment (Q-B7 default) | sign in | ✘, no Delete button | ✘ | ✘, no Delete button | ✘ |

### Happy Path
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| H1 | Posts a comment on their own snag and sees it with their name | Uno | Uno's In Progress snag | its page › type in the comment box › Post | back on the snag's page; "1 comment in 1 thread"; Uno's name and the text | feature js · spec/features/snag/comment_snag_spec.rb |
| H2 | Replies to the reporter on their snag | Adam | Uno's snag with Uno's comment | POST a reply (parent = Uno's comment) | saved as a reply by Adam; redirected to the snag's page | request · spec/requests/snag_comments_spec.rb |
| H3 | Shows the reporter the admin's reply under their comment | Uno | Uno's comment, Adam's reply | visit the snag's page | the thread with Adam's reply under it, "2 comments in 1 thread" | feature · comment_snag_spec |
| H4 | Comments on any snag | Sam | Uno's snag | POST a comment | saved; redirected to the snag's page | request · snag_comments_spec |

### Negative Path
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| N1 | Sends Gary to sign in when he posts a comment | Gary | Uno's snag | POST a comment | redirected to sign in; no comment | request · snag_comments_spec |
| N2 | Doesn't find someone else's snag for an app user's comment | Ulrika | Uno's snag | POST a comment | 404; no comment | request · snag_comments_spec |
| N3 | Doesn't find someone else's snag for a content creator's comment | Charlie | Uno's snag | POST a comment | 404; no comment | request · snag_comments_spec |
| N4 | Refuses an empty comment and says why | Uno | Uno's snag | POST a blank body | back on the snag's page, "Body can't be blank"; no comment | request · snag_comments_spec |
| N5 | Refuses to let someone else edit the reporter's comment | Ulrika | Uno's comment on his snag | PATCH the comment | "Not authorised."; text unchanged | request · snag_comments_spec |
| N6 | Never deletes a comment on a snag, not even the author's or an admin's (Q-B7) | Uno, then Adam (one example each) | Uno's comment | DELETE the comment | refused, "Not authorised."; comment kept | request · snag_comments_spec |
| N7 | Shows no Delete button on a snag's comments (Q-B7) | Adam | Uno's comment | visit the snag's page | no Delete on it | feature · comment_snag_spec |
| N8 | Doesn't hang a reply off a comment from another snag | Uno | Uno's snag; Sam's snag with Sam's comment | POST a reply to Uno's snag with Sam's comment as parent | refused (404) or saved as a top-level comment on Uno's snag, never a reply to Sam's | request · snag_comments_spec |

### Alternative Paths
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| A1 | Edits their own comment | Uno | Uno's comment | PATCH a new body | updated; back on the snag's page | request · snag_comments_spec |
| A2 | Comments on their own closed snag | Uno | Uno's Done snag | POST a comment | saved | request · snag_comments_spec |
| A3 | Points the reporter to the comments when the snag can't be edited | Uno | Uno's In Progress snag | visit its page | "You can change a snag only while it's New. Add a comment below instead." | feature · spec/features/snag/edit_snag_spec.rb |
| A4 | Still lets Chronicle readers delete their own comment (Q-B7 is Snag only) | Charlie | Charlie's comment on a Blog Post | DELETE it | deleted, as today | request · snag_comments_spec |

### Edge Cases
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| E1 | Shows an empty comments panel with the comment box on a snag with none | Uno | Uno's snag | visit its page | "0 comments in 0 threads" and the box | feature · comment_snag_spec |
| E2 | Counts a snag's comments | — | a snag | add a comment and a reply | `comments_count` 2; a new snag starts at 0 | model · spec/models/snag_spec.rb |
| E3 | Loads a snag's comments without N+1 queries | Adam | Uno's snag with comments from Uno and Adam, one reply | GET the snag's page | no Bullet warning | request · spec/requests/eager_loading_spec.rb |

**Totals:** Happy 4 · Negative 8 · Alternative 4 · Edge 3 = **19**.

### Assumptions
- Pat Pending and Sue Suspended left out, as in Blocks 1–3.
- No new Policy examples: who may read a Snag is already tested, and comments reuse it.
- Reply-to-a-reply flattening, Trix formatting and the Edit/Reply toggles are already covered by the
  Chronicle and Cookbook comment specs; not repeated here.


## Block 5: Report from anywhere

### Scope
Resource: Snag. Action: **Create**, reached from a new place: a small "Report A Snag" text link in the
footer of every page (Q-B1, Option A). The form opens with the **App** chosen from the page the user was on,
and the snag keeps that page (`page_url`, a column since Block 1, unused until now). Show changes: the
snag's page shows **Page**. Not in this block: the home page link (with home page Block 3), List, Edit and
Delete (unchanged).

**Proposals in this design** (say if any is wrong):
* **The link:** "Report A Snag" in the footer's build row, for signed-in users who may report (Policy
  `can_create?` on `:snag`, so a revoked Snag AppPermission hides it too). Not on the report form itself.
  It goes to `/snag/snags/new?from=<the page's path>`.
* **The path only, no query string** (`/blog-posts?category=7` → `/blog-posts`): filters and tokens don't
  belong in a report. Max 500 characters.
* **The App is worked out on the server from the path**, not from the left nav: the path is matched to the
  controller that serves it, and that controller to an app (Occasions, Chronicle, Cookbook, Dossier, Docket,
  Snag). Everything else (home, About, Contact, Settings, User Guide, sign-in, admin pages, a path that
  doesn't exist) is **Core**. Reason: the left nav section can't be used, because it calls the home page
  "Occasions".
* **The reporter can still change the App** before sending; the form says "Reported from <path>" under
  the App so they know where it came from.
* **Only a path on this site is kept**: it must start with one "/"; a full URL (`https://…`, `//…`) or
  anything else is dropped quietly (the snag is still saved, without a Page). Never editable afterwards,
  by the reporter or an admin (the system sets it).
* **Page on the snag's page** for the reporter and admins, as a link to that path; "—" when there's none.
* Commits: `Main: feat:` for the footer link, `Snag: feat:` for the form and the page (Block 5 heading).

### Persona × action matrix
| Action | Gary | Uno, Ulrika | Charlie, Chris, Curtis | Adam | Sam |
|---|---|---|---|---|---|
| Footer "Report A Snag" link | not shown | ✔ | ✔ | ✔ | ✔ |
| ... with Snag reporting revoked (AppPermission) | — | not shown | not shown | — | — (bypasses AppPermission) |
| Form opens with the page's App and "Reported from" | sign in | ✔ | ✔ | ✔ | ✔ |
| Page on the snag's page | — | own snag | own snag | ✔ | ✔ |
| Change Page afterwards | — | ✘ (ignored) | ✘ (ignored) | ✘ (ignored) | ✘ (ignored) |

### Happy Path
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| H1 | Opens the report form from a recipe with Cookbook chosen and the page named | Charlie | a recipe | its page › footer "Report A Snag" | the form; App Cookbook selected; "Reported from /recipes/<slug>" | feature · spec/features/snag/report_from_anywhere_spec.rb |
| H2 | Saves the page the snag was reported from | Uno | — | POST a snag with page_url "/recipes/pasta" | saved with that page_url | request · spec/requests/snags_spec.rb |
| H3 | Works out each app from a path | — | — | `Snag.app_for_path` on /events/1, /blog-posts/x, /recipes/x, /dossier/engagements, /docket, /snag/snags/mine, / , /settings | event_tracker, blog_posts, recipes, dossier, docket, snag, core, core | model · spec/models/snag_spec.rb |
| H4 | Shows the Page on the snag's page, to the reporter and to an admin | Uno, then Adam (one example each) | Uno's snag with page_url "/recipes/pasta" | visit its page | Page "/recipes/pasta", a link | feature · spec/features/snag/report_from_anywhere_spec.rb |

### Negative Path
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| N1 | Shows Gary no Report A Snag link in the footer | Gary | — | visit the home page | no link | request · spec/requests/footer_spec.rb |
| N2 | Hides the footer link from someone whose Snag reporting is revoked | Uno | AppPermission snag, can_create false | visit the home page | no link | request · footer_spec |
| N3 | Drops a Page that isn't a path on this site, and still saves the snag | Uno | — | POST page_url "https://evil.example/x", then "//evil.example", then "javascript:alert(1)" (one model example) | snag saved; page_url blank | model · snag_spec, request · snags_spec |
| N4 | Never changes the Page on an edit, from the reporter or an admin | Uno, Adam | Uno's New snag, page_url "/recipes/pasta" | PATCH page_url "/dossier" | still "/recipes/pasta" | request · snags_spec |
| N5 | Ignores a `from` that isn't a path on this site | Uno | — | GET new?from=https://evil.example/x | no "Reported from"; the hidden Page empty; default App | request · snags_spec |

### Alternative Paths
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| A1 | Opens the form from Snag's left nav with no page and the usual App | Uno | — | GET new (no from) | no "Reported from"; no Page | request · snags_spec |
| A2 | Keeps the reporter's own App choice over the page's | Uno | — | POST page_url "/recipes/pasta", app "dossier" | app dossier, page_url kept | request · snags_spec |
| A3 | Keeps the page and the App when the form comes back with an error | Uno | — | POST a blank Summary with page_url "/recipes/pasta", app "recipes" | 422; "Reported from /recipes/pasta"; Cookbook still selected | request · snags_spec |
| A4 | Drops the query string from the page | — | — | page_url "/blog-posts?category=7" | "/blog-posts" | model · snag_spec |

### Edge Cases
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| E1 | Calls a page that doesn't exist Core, and keeps it | — | — | `app_for_path("/no-such-page")`; save with it | core; page_url kept | model · snag_spec |
| E2 | Drops a Page over 500 characters | — | — | page_url "/" + 600 × "a" | blank | model · snag_spec |
| E3 | Leaves the footer link off the report form itself | Uno | — | visit Report A Snag | no footer link | request · footer_spec |
| E4 | Shows "—" for Page when the snag has none | Uno | Uno's snag with no page_url | visit its page | Page "—" | feature · report_from_anywhere_spec |

**Totals:** Happy 4 · Negative 5 · Alternative 4 · Edge 4 = **17**.

### Assumptions
- Pat Pending and Sue Suspended left out, as in Blocks 1–4.
- The home page link waits for home page Block 3; the footer link is on the home page already.
- No migration: `page_url` exists (Block 1).


## Block 6: Claude Code, the ToDo files, and the Description box

### Scope
Three parts, one PR:
1. **The Description box** (Nik's change): load Trix's stylesheet on the Snag form, then a border, a white
   background and padding on the editor.
2. **`snag:report`**, a rake task Claude Code (or Nik) runs in a terminal to report one snag (Q-B4).
3. **`snag:import_todos`**, a rake task that reads the open `- [ ]` items in
   `docs/context-prompts/active/*_ToDo*.md` and makes one snag each: `plan` shows what it would do, `apply`
   does it. The real run on development follows the data-import skill after the merge (backup, dry run,
   the verifier, Nik's OK, apply, check); production is Nik's to run later (Claude never runs it).

No page, controller or Policy change: both tasks are operator tools with no web persona (matrix: "Report
from the terminal: operator only"). The logic lives in two services, `SnagReportService` and
`SnagTodoImportService`, so the specs test them directly and the rake tasks stay thin.

**Proposals in this design** (say if any is wrong):
* **`snag:report`:** `bin/rails "snag:report[Summary,app,kind]" DESCRIPTION_FILE=path`. `app` is an App key
  (`recipes`, `core`, …); `kind` is optional (Bug). Prints "Snag #N reported: /snag/snags/N"; on a problem
  it prints why and exits non-zero, nothing saved. Status New, Priority Medium, Source Claude Code.
* **Reporter** (Q-B5, Option A): Nik's account, found as the first System Admin (lowest id), so his email is
  never typed or stored in the repo; `REPORTER_EMAIL=…` picks someone else. No System Admin and no
  `REPORTER_EMAIL`: it refuses.
* **Import, file → App:** Chronicle_ToDos → Chronicle, Occasions_ToDos → Occasions, Docket_ToDos → Docket,
  Snag_ToDos → Snag; BergstromDomain_ToDo and Claude_ToDos → Core.
* **Import, each item:** the item's text with its continuation lines (and nested bullets) is the
  Description, ending "Imported from <file>, <section heading>"; the **Summary** is its first sentence,
  without the severity tag and Markdown marks (`**`, backticks), cut to 120 characters with "…".
  **Type**: Bug in a "Review findings not fixed" section, Other elsewhere. **Priority** from the tag:
  CRITICAL or BLOCKING → Critical, HIGH or [8]–[10] → High,
  MEDIUM or [5]–[7] → Medium, LOW, LISTED or [1]–[4] → Low, no tag → Medium. **Source**: a new value
  **ToDo file** (`todo_file`; a string enum, no migration), so imported snags can be told from Claude's
  own reports. Reporter as for `snag:report`.
* **Running it twice adds nothing**: an item whose Summary and App already exist on a `todo_file` snag is
  "skip as existing" in the plan. `- [x]` items are skipped. `apply` creates everything in one transaction:
  if one snag is invalid, none is saved and it says which item.
* **Q-B6 default (Option B):** the files stay the master copy until Snag is in production, so nothing
  is ticked or removed from them; Block 6 only reads them.

### Persona × action matrix
No web action changes. The Description box is on the Report and Edit forms, which every persona who could
reach them before still reaches (Blocks 1–2); the two rake tasks have no web persona.

### Happy Path
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| H1 | Loads Trix's stylesheet on the Report and Edit forms | Uno | Uno's New snag | GET new; GET edit | each page links `actiontext` CSS | request · spec/requests/snags_spec.rb |
| H2 | Reports a snag for Claude Code, New and Medium, from the first System Admin | — | Sam (sys admin) | `SnagReportService.call(summary:, description:, app: "recipes")` | saved; reporter Sam; source claude_code; New; Medium; Bug | service · spec/services/snag_report_service_spec.rb |
| H3 | Reports from the terminal and prints where the snag is | — | Sam; a description file | invoke `snag:report[...]` with DESCRIPTION_FILE | one snag; output "Snag #N reported: /snag/snags/N" | task · spec/lib/tasks/snag_rake_spec.rb |
| H4 | Plans one snag per open ToDo item with its App, Type, Priority, Summary and Description | — | a fixture ToDos file: a review section with [6], HIGH and LISTED items, an Open section with an untagged item | `SnagTodoImportService.new(paths).plan` | four "create" rows: Medium/High/Low/Medium; Bug, Bug, Bug, Other; App from the file name; Description ends "Imported from …" | service · spec/services/snag_todo_import_service_spec.rb |
| H5 | Applies the plan, creating the snags as ToDo-file snags | — | as H4 | `apply` | four snags, source todo_file, reporter Sam; the log lists their ids | service · snag_todo_import_service_spec |

### Negative Path
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| N1 | Refuses an unknown App and saves nothing | — | Sam | call with app "gallery" | error "App is not included in the list"; no snag | service · snag_report_service_spec |
| N2 | Refuses a blank Summary or Description and says which | — | Sam | call with summary "" | error names Summary; no snag | service · snag_report_service_spec |
| N3 | Refuses when there is no System Admin and no REPORTER_EMAIL | — | no sys admin | call | error "No reporter: …"; no snag | service · snag_report_service_spec |
| N4 | Refuses an unknown REPORTER_EMAIL, and the task exits non-zero | — | Sam | invoke the task with REPORTER_EMAIL=nobody@example.com | output names the problem; SystemExit with failure; no snag | task · snag_rake_spec |
| N5 | Leaves out ticked `- [x]` items | — | a fixture with one ticked item | plan | not in the plan | service · snag_todo_import_service_spec |
| N6 | Skips items already imported | — | apply once | plan again | every row "skip as existing"; apply adds nothing | service · snag_todo_import_service_spec |
| N7 | Saves nothing when one item would be invalid, and names it | — | a fixture whose item can't become a snag (e.g. the App is retired: a stubbed file → App map) | apply | no snags; the error names the file and line | service · snag_todo_import_service_spec |

### Alternative Paths
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| A1 | Uses REPORTER_EMAIL when given | — | Sam, Adam | call with reporter_email Adam's | reporter Adam | service · snag_report_service_spec |
| A2 | Takes the Type from the task and keeps the description's paragraphs | — | Sam; a two-paragraph file | `snag:report[...,new_feature]` | New Feature; two paragraphs in the Description | task · snag_rake_spec |
| A3 | Cuts a long first sentence to 120 characters with an ellipsis | — | an item of 300 characters with no full stop | plan | Summary 120 characters, ending "…" | service · snag_todo_import_service_spec |
| A4 | Files BergstromDomain and Claude items under Core | — | fixtures named BergstromDomain_ToDo.md, Claude_ToDos.md | plan | App core | service · snag_todo_import_service_spec |

### Edge Cases
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| E1 | Refuses a Summary over 120 characters from the terminal (no silent cut) | — | Sam | call with 121 characters | error names Summary; no snag | service · snag_report_service_spec |
| E2 | Strips Markdown marks and the severity tag from the Summary | — | item `- [ ] MEDIUM \`app/x.rb:8\` (as of abc): **Something** breaks. Fix: …` | plan | Summary "app/x.rb:8 (as of abc): Something breaks." | service · snag_todo_import_service_spec |
| E3 | Plans nothing for a file with no open items | — | a file with only headings | plan | empty | service · snag_todo_import_service_spec |
| E4 | Keeps continuation lines and nested bullets with their item | — | an item over three lines with a nested bullet | plan | one row; Description has all of it; the nested bullet isn't its own snag | service · snag_todo_import_service_spec |

**Totals:** Happy 5 · Negative 7 · Alternative 4 · Edge 4 = **20**. The Description box's look (border,
white background, dark mode) is a manual check.

### Assumptions
- The import's specs write their own ToDo files to a temporary folder, never the real ones, so the specs
  don't change when the files do.
- The real import (108 open items today) is run after the merge, per the data-import skill, and its plan
  goes to Nik before `apply`.

---

## Phase 2: Pagination and the count (Snags #148, #115, #98)

Nik, 2026-12-24: the Pagy gem (Option A), 25 per page; #109 next.

### Scope
All Snags (admins) and My Snags (every signed-in user): a count line above the table, page links under it (only when there's more than one page), 25 per page. Not applicable: new actions or permissions (who sees which list is unchanged).

- Count line (`snag-count`): All Snags with no filter chosen says "N open snags"; with a filter "N snags matching these filters"; My Snags "N snags". Over one page: "Showing 26–30 of 30 …". One snag: "snag".
- Page links keep the filters and sort; applying filters or re-sorting starts at page 1.
- A page past the last goes to the last page; a page that isn't a positive number is page 1.
- #98: the default All Snags view with every snag closed says "No open snags." ("No snags match these filters." stays for a chosen filter that finds nothing.)

### Happy Path
| ID | Test | Persona | Expected | Level · file |
|---|---|---|---|---|
| H1 | All Snags shows 25 of 30 open snags with the count and page links | Adam Admin | 25 rows; "Showing 1–25 of 30 open snags"; page 2 link | feature · spec/features/snag/all_snags_spec.rb |
| H2 | Page 2 shows the rest | Adam Admin | 5 rows; "Showing 26–30 of 30 open snags" | feature · same |
| H3 | My Snags pages and counts the user's own snags | Uno User | 25 of 27; "Showing 1–25 of 27 snags"; page 2 has 2 | feature · spec/features/snag/my_snags_spec.rb |

### Negative Path
| N1 | A page that isn't a positive number shows page 1 | Adam Admin | `?page=abc` and `?page=0`: page 1, no error | request · spec/requests/snags_spec.rb |
| N2 | My Snags never counts or pages other people's snags | Uno User | Ulrika's 30 snags don't appear in Uno's count | request · same |

### Alternative Paths
| A1 | Page links keep the filters and the sort | Adam Admin | page 2 of a filtered, sorted list keeps both | feature · all_snags_spec.rb |
| A2 | Re-sorting from page 2 starts again at page 1 | Adam Admin | sort link has no page | feature · same |
| A3 | A chosen filter counts as "matching these filters" | Adam Admin | "3 snags matching these filters" | feature · same |

### Edge Cases
| E1 | Exactly 25 snags: count, no page links | Adam Admin | "25 open snags"; no nav | feature · all_snags_spec.rb |
| E2 | One snag: singular | Uno User | "1 snag" | helper · spec/helpers/snags_helper_spec.rb |
| E3 | A page past the last goes to the last page | Adam Admin | `?page=9` with 30 snags → page 2, filters kept | request · spec/requests/snags_spec.rb |
| E4 | Every snag closed, no filter chosen: "No open snags." (#98) | Adam Admin | empty state text | feature · all_snags_spec.rb |
| E5 | The count text for each case | — | open / matching / mine, singular and "Showing x–y of z" | helper · snags_helper_spec.rb |

## Phase 2: A stable key for ToDo imports (Snag #109)

Nik, 2026-12-24: the key is the SHA-256 of the item's full text (spacing ignored, no file or app), so an edited item counts as new; snags imported before keys existed get their key on the next import, matched once by Summary in any app (Option A). `snags.todo_key`, unique where set.

| ID | Test | Expected | Level · file |
|---|---|---|---|
| H1 | A created snag stores its item's key | todo_key = SHA-256 of the full text | service · snag_todo_import_service_spec.rb |
| N1 | A new item sharing a first sentence with an older one is imported | create, not skip | service |
| N2 | An edited Summary in Snag doesn't make the item import again | skip | service |
| A1 | An item moved to another app's file is recognised by its key | skip, same snag | service |
| A2 | A snag imported before keys existed gets its key, once, by Summary in any app | update, then skip | service |
| E1 | Two items with the same Summary: only the first claims the old snag | update, create | service |
| E2 | A snag reported in the app or by Claude Code is never matched | create | service |
| E3 | Two snags can't share a key; many can have none | validation + partial unique index | model · snag_spec.rb |
| E4 | The task reports the keys it stored | "update 1" (dry run), "keys stored 1" (apply) | rake · snag_rake_spec.rb |

# OPEN QUESTIONS
## ⭐ Needed before Block 1

**⭐ Q-B1. Where can a user report from?** (Nik's question: a button on every page would be messy.)
* **Option A:** a small "Report A Snag" text link in the footer of every page, plus Snag's left nav,
  its landing page and a home page link. The footer link fills in the page and the app.
* **Option B:** only from Snag (left nav, landing page) and the home page link; the reporter picks the app.
* **Option C:** a floating button in the corner of every page.

Default: **Option A**: it's always one click away, it knows where the user was, and the footer is
already small print, so pages don't get busier. (The footer link itself comes in Block 5.)

A: Option A (Nik, 2026-12-19).

**⭐ Q-B2. What do the link and button say?** (Reports include New Feature and Other, not only bugs.)
* **Option A:** "Report A Snag".
* **Option B:** "Report A Bug".
* **Option C:** "Report An Issue".

Default: **Option A**: it matches the app's name and covers features too.

A: Option A, "Report A Snag" (Nik, 2026-12-19).

**⭐ Q-D1. Description editor** ("basic formatting: bold, bullet points").
* **Option A:** the rich-text editor Comments already use (Trix / ActionText): bold, italics, bullets,
  links, and images pasted or dropped in.
* **Option B:** the Markdown editor from Chronicle and Cookbook.

Default: **Option A**: it's what non-technical friends and family expect, and it can hold screenshots.

A: Option A, the Trix / ActionText editor (Nik, 2026-12-19).

**⭐ Q-D2. Screenshots.**
* **Option A:** in the Description: paste or drop images into the editor, as many as needed.
* **Option B:** a separate "Screenshot" upload field (one image) under the Description.
* **Option C:** both.

Default: **Option A**: one place for text and pictures, any number of them. (Correction, 2026-12-19: the
editor's script, `@rails/actiontext`, already includes Active Storage's direct upload, so images can be
pasted with no extra JavaScript.)

A: Option A, pasted into the Description (Nik, 2026-12-19).

**⭐ Q-D3. Priority values** (admins only).
* **Option A:** Critical, High, Medium, Low.
* **Option B:** P1, P2, P3, P4.
* **Option C:** High, Medium, Low.

Default: **Option A**: familiar from test management, and Critical stands out for "the site is broken".

A: Option A, Critical / High / Medium / Low; Medium by default and never blank (Nik, 2026-12-19).

**⭐ Q-D4. Statuses.** Nik's list is New, In Progress, Blocked, Done.
* **Option A:** those four only; a snag that won't be fixed is closed as Done with a comment saying why.
* **Option B:** add **Won't Do** (closed without a fix: not reproducible, a duplicate, or declined).

Default: **Option B**: Done then always means "fixed or built", which keeps the reporter's view honest
and the later metrics right.

A: Option B, add Won't Do (Nik, 2026-12-19).

**⭐ Q-P1. When can the reporter change their snag?**
* **Option A:** only while it's New; after that they add a comment instead.
* **Option B:** until it's Done (or Won't Do).
* **Option C:** always.

Default: **Option A**: once Nik has started on it, the report shouldn't change under him; new
information goes in a comment, where he'll see it.

A: Option A, only while New; after that, comments (Nik, 2026-12-19).

## Can wait

**Q-B7. (Block 4) May a comment on a snag be deleted?**
* **Option A:** as in Chronicle and Cookbook: the author or an admin deletes it.
* **Option B:** nobody deletes one; the author can still edit theirs. The conversation stays as the
  snag's history, like the snag itself ("nothing deleted").

Default: **Option B**: it follows your rule that nothing in Snag is deleted.

A: Option B (Nik, 2026-12-20). Nik agreed the rest of the Block 4 design ("Build").

**Q-P2. (Block 2) A user opens someone else's snag by its URL.**
* **Option A:** "Not authorised." and back to My Snags, like the rest of the site.
* **Option B:** a 404, so they can't tell the snag exists.

Default: **Option A**: the site's usual behaviour; snag numbers aren't secret.

A: "Suggest a simple app, i.e. users can only see their own snags" (Nik, 2026-12-19). So a user's snags are looked up only among their own (`current_user.snags.find`): someone else's number isn't found, the same as a number that doesn't exist (404, Option B in effect). Admins look up any snag.

**Q-B3. (Block 3) Can an admin report a snag on someone's behalf** (e.g. something a friend mentioned in
a message), with that friend as the Reporter?
* **Option A:** no, the admin is the reporter and names the friend in the Description.
* **Option B:** yes, admins can pick the Reporter when reporting.

Default: **Option A**: Reporter stays "who pressed the button", as Nik's rule says.

A: Not now (Nik, 2026-12-19): the admin reports it and names the friend in a comment; may come later.

**Q-B4. (Block 6) How does Claude Code add snags?**
* **Option A:** a rake task run in the terminal against the development database now; in production
  Nik runs it (Claude never runs production commands).
* **Option B:** an API endpoint with a personal token, so Claude can post to production directly.

Default: **Option A**: no new way into the production site; an API can come later.

A: Option A, a rake task (Nik, 2026-12-20).

**Q-B5. (Block 6) Who is the Reporter of a snag that Claude Code adds?**
* **Option A:** Nik's own account, with Source "Claude Code".
* **Option B:** a separate "Claude" user account.

Default: **Option A**: no extra account to manage; Source shows where it came from.

A: Option A, Nik's account, found as the first System Admin; `REPORTER_EMAIL` picks someone else (Nik, 2026-12-20).

**Q-B6. (Block 6) Once the ToDo files are imported, which one is the master copy?**
* **Option A:** Snag, from the import on; the `*_ToDos.md` files are retired.
* **Option B:** the files, until Snag is in production; then Snag.

Default: **Option B**: the development database can be reset, so the files stay the safe copy until
production.

A: Option B, the files stay the master copy until Snag is in production (Nik, 2026-12-20).

## Answered before Block 0
**⭐ Q-S1. Technical name, commit prefix and route** (replaces question 1 below).
* **Option A:** the brand everywhere, like Dossier: prefix `Snag`, enum key `snag`, route `/snag`.
* **Option B:** prefix `Defects`, key `defects`, route `/snag`.

Default: **Option A**: one name is simpler.

A: Default taken: Option A (Nik, 2026-12-18).

**⭐ Q-S2. App icon** (Lucide, checked free on 2026-12-18).
* **Option A:** `flag` (flag a problem).
* **Option B:** `message-square-warning`.
* **Option C:** `life-buoy` (help). (`bug` is free too.)

Default: **Option A**: short, calm, and clear at nav size.

A: `bug` (Nik, 2026-12-18).

**⭐ Q-S3. Is the landing page public?**
* **Option A:** yes, Gary sees what Snag is (reporting still needs a sign-in, see question 3 below).
* **Option B:** signed-in users only.

Default: **Option A**: like every other app.

A: Default taken: Option A (Nik, 2026-12-18).

Question 2 below (own app or a footer feature) is answered: its own app in the Personal Apps menu (Nik, 2026-12-18).

**Earlier questions from the 2026-12-16 draft:** 1 (technical name) is Q-S1; 2 (own app) answered: its own
Personal app; 3 (may guests report) answered: signed-in users only, sign-up report in Phase 2; 4 (see
others' reports) answered: only your own; 5 (manual-testing and review findings) is Q-B6 and Phase 2;
6 (screenshots) is Q-D2.

## Snag snags specs (PR 2, specs only; Snags #90, #92, #94, #97, #99, #100, #102, #108, #186)

### Scope
Review findings left from Blocks 0-5 and PR #227. Specs only: no behaviour changes, so every case should pass first time; a case that fails has found a bug, which is reported, not hidden. #91 waits for Snag's first guide page; #112 (the ToDo importer's dry-run lines) is proposed Won't Do like #110 and #111, since no more ToDo files will be imported.

### Cases
| ID | Snag | Section | Test | Persona | Expected | Level · file |
|---|---|---|---|---|---|---|
| S1 | #90 | Negative Path | Ends Pat's and Sue's open sessions on the Snag landing page and shows them the guest view | Pat, Sue (session made while not active) | Sign In To Report A Snag; no Report A Snag, no Actions heading; no sessions left | request · spec/requests/snag_landing_spec.rb (new) |
| S2 | #92 | Edge Cases | Replaces "Is public: a guest sees it" (a repeat of Happy Path) with: Report A Snag's address sends a signed-out visitor to sign in, and signing in lands on the report form | Uno, signed out | sign-in page; after signing in, New Snag form | feature · spec/features/pages/snag_spec.rb |
| S3 | #94 | Edge Cases | The double-submit example also checks the button is disabled while the report is in flight | Uno | `snag-submit` disabled and "Reporting…" at turbo:submit-start, where the second click is sent (build: Turbo disables it then, not on the click) | feature js · spec/features/snag/report_snag_spec.rb |
| S4 | #97 | — | `set_trix` moves to spec/support/trix_helper.rb; the five copies go | — | the five files pass unchanged | spec/support |
| S5 | #99 | Negative Path | Adam's Report A Snag form has no Status, Priority or Fixed In | Adam | no such fields in GET /snag/snags/new | request · spec/requests/snags_spec.rb |
| S6 | #100 | — | "Refuses a Fixed In over 100 characters" moves from Edge Cases to Negative Path | — | same example | model · spec/models/snag_spec.rb |
| S7 | #102 | Negative Path | Refuses an app user commenting on a Blog Post they can't read | Uno | redirect with "Not authorised."; no comment | request · spec/requests/snag_comments_spec.rb |
| S8 | #102 | Negative Path | Refuses a content creator commenting on a Recipe they can't read | Chris | as S7 | request · same |
| S9 | #102 | Negative Path | Refuses an app user deleting someone else's Blog Post comment | Uno | "Not authorised."; comment kept | request · same |
| S10 | #108 | Alternative Paths | From a recipe's footer link, changes App to Snag and sends the report | Charlie | the snag saved with app Snag and the recipe's page | feature js · spec/features/snag/report_from_anywhere_spec.rb |
| S11 | #186 | Negative Path | Refuses Chris (not the reporter) editing and deleting a comment on Uno's snag | Chris | 404; comment kept | request · snag_comments_spec.rb |
| S12 | #186 | Negative Path | Refuses Uno editing Adam's comment on Uno's own snag | Uno | 404; comment unchanged | request · same |
| S13 | #186 | Negative Path | Refuses an app user editing someone else's Blog Post comment | Uno | "Not authorised."; comment unchanged | request · same |
| S14 | #186 | Negative Path | Refuses Sam deleting a comment on a snag | Sam | "kept as its history"; comment kept | request · same |
| S15 | #185 | — | (added in the build) The edit example sets the Summary through the DOM and checks it: in a busy run fill_in's keystrokes didn't all reach the field | Uno | the combination that failed every time passes | feature js · spec/features/snag/edit_snag_spec.rb |

Not specced (#186's last point): a comment's author can still edit or delete their comment on a Blog Post or Recipe they can no longer read. Behaviour unchanged since before the Snag app; decide separately whether it should change.
