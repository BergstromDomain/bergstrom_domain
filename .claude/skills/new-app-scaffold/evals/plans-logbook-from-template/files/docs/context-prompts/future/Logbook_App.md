# TASK
* Plan the development of a [DESCRIPTION] app to be integrated into BergstromDomain.
* The app should be named [APP NAME] and added to 'TopNav >> Personal Apps' or 'TopNav >> Professional Apps' (per Category below), sorted alphabetically among existing apps.
* **Category:** [Personal | Professional]. Personal apps (friends and family: Chronicle, Cookbook, Occasions) use the light theme; Professional apps (recruiters and work: Dossier) use the dark theme. It sets the app's top-nav menu, its page theme and its landing page image style.
* **Tag line:** [one sentence, e.g. "Collect, cook, and share your favourite recipes."]. Shown under the app's name in its menu and as the landing page subtitle (`AppCatalog`). A planned app appears under "Coming soon" on the home page only once it has a tag line here and a landing page image (`docs/design/landing-pages/<Name>_Landingpage_Wide.png`).
* Outline the main development blocks for the app before writing any code.
* **Confirmation gate:** before starting a new development block, summarise what you know so far (decisions made, assumptions carried forward) and ask me to confirm and/or answer any open design questions before progressing. Do not skip ahead to implementation on an unconfirmed block.
* Follow existing project conventions without restating them here: TDD (Red → Green → Refactor), the four-section spec structure (Happy / Negative / Alternative / Edge), the `<App>: <type>: <description>` commit format, and the bundler-audit → brakeman → rubocop → rspec pre-push chain. Flag it explicitly if this app needs an exception to any of these.

---

# APP DESCRIPTION
*(Fill in per app — what should users be able to do?)*
  * Create [ITEM] (Draft by default / other initial state)
  * Publish [ITEM]
  * Edit both Draft and Published [ITEM]
  * Delete own [ITEM]
  * [Ownership model — single author? shared/co-author edit rights?]
  * [Content format(s) — Raw/Markdown vs Formatted/WYSIWYG, if applicable]
  * [Content types supported — text, images, video, tables, links, embedded documents]
  * [Metadata fields — author(s), taxonomy, status, created date, counters]
  * Browsing and filtering by [dimensions]
  * Searching ([fields] for [terms])

---

# DESIGN GUIDELINES
- Use the existing Authentication and Authorisation model (global roles: Visitor, App User, Content Creator, Admin, System Admin).
- Use the existing Data Classification model (Private / User's Circle / Public).
- The app should have its own landing page, consistent with other apps' landing pages.
- The app should have a left nav bar, consistent with other apps (see Left Navbar block).
- Follow the established design system: the app's Category theme (Personal: light, daylight and dusk blue, pill buttons, rounded headings; Professional: dark, graphite and teal, square buttons), all colours as tokens in `application.css`, Lucide icons, `.show-panel` / `.resource-form` conventions — flag if this app needs a deliberate departure.
- Buttons: use the existing `.btn`/`.btn-primary`/`.btn-secondary`/`.btn-danger`/`.btn-primary-action` classes — coloured per role (primary, secondary, Delete) and per theme, every colour a token; see rails-conventions `references/views.md`, Buttons. Button text is always title case (every word capitalised, no exceptions for minor words). A button that navigates back to an index/parent page is labelled plain `Back`, not `Back to X`. See rails-conventions' `references/views.md`, Buttons.
- All CSS lives in `app/assets/stylesheets/application.css` — it's the only stylesheet actually served (see rails-conventions' `references/views.md`, Stylesheets, before touching anything under `base/`/`layouts/`/`components/`).
- Page sizing: classify each of the app's resources as "normal" data (gets full-width New/Show/Edit pages) or "reference" data (gets narrow, centered New/Show/Edit pages, at the same width as its New/Edit form). New/Edit forms default narrow (`.resource-form` alone) — add `.resource-form--wide` for a normal-data resource. Show pages default full width (no wrapper) — wrap a reference-data resource's `.show-panel`s in `.page-content--half`. See rails-conventions' `references/views.md`, Page sizing.
- Use the existing global Toast component for Create/Update/Delete/Publish feedback (`Toastable` concern in `app/controllers/concerns/toastable.rb`, `shared/_toast` partial) — don't invent ad hoc flash messages. See the Toasts development block below.
- Pick one Lucide icon for the app itself (distinct from any per-item/taxonomy icons) — validate it exists in the installed `lucide-rails` set before committing to it. This app icon is what the Left Navbar's landing-page link and any future App Settings entry (see the User Settings feature) use; a mismatched or invalid icon name silently fails to render rather than raising. (Potential future improvement: derive this icon from the app's own landing-page image instead of picking one by hand.)
- [Any app-specific guideline, e.g. mobile/responsive priority, offline support, embed restrictions]

---

# PERMISSIONS MATRIX
*(Fill in — replaces scattering permission rules through prose below. One row per action.)*

| Action | Visitor | App User | Content Creator | Admin | Sys Admin |
|---|---|---|---|---|---|
| View published [ITEM] | | | | | |
| Create [ITEM] | | | | | |
| Edit own [ITEM] | | | | | |
| Edit others' [ITEM] (co-author) | | | | | |
| Publish/Unpublish [ITEM] | | | | | |
| Delete own [ITEM] | | | | | |
| CRUD [Taxonomy] | | | | | |
| Comment | | | | | |
| Restore soft-deleted [ITEM] | | | | | |

---

# DATA MODEL
*(Fill in before the CRUD blocks — don't let schema decisions hide inside UI descriptions.)*
* Entities and key fields: [ITEM], [Taxonomy], Comment, Reaction, etc.
* Relationships: e.g. [ITEM] has_many :authors through join table; [ITEM] belongs_to :[taxonomy leaf]
* Soft-delete / retention rules: [e.g. deleted [ITEM] retained N days, restorable by Admin]
* Any denormalised/cached counters (comment count, reaction score) and how they're kept in sync
* Identifying label for [ITEM] (needed for Toasts — implement as `#to_toast_label` on the model, e.g. `title` or `name`)

---

# DEVELOPMENT BLOCKS

## Create [ITEM]
* Title Frame
  * Title — String — Mandatory
  * [ITEM] Image — Upload image — Optional
* Metadata Frame
  * [ITEM] Category — Dropdown list — Optional for create, Mandatory for publishing
    * Categories are created by Admins, consistent with existing taxonomy patterns (e.g. Event Types)
* [ITEM] Content Frame
  * TBD — fill in per app (body/content fields, format toggle if applicable)
* Action Frame
  * Cancel | Save | Publish

## List [ITEM]
* Columns to display: TBD

## Read [ITEM]
* Title Frame
  * Title — String — Mandatory
  * Image — Image — if none, show Category icon if selected, else blank
* Metadata Frame
  * [Taxonomy path] — show populated levels only
  * Main Author — String
  * Comment Count
  * Reaction/Like Count
* Content Frame
  * Formatted content
  * Like/React control
* Comments
  * List of comments
* Action Frame
  * Back to [Index] | Edit | Publish/Unpublish | Delete — see Permissions Matrix for who sees what; Publish/Unpublish label depends on current status

## Publish [ITEM]
Data validation for Publish:
* Unique '[User: Title]' (or other uniqueness rule)
* Category/taxonomy present
* Content present

## Edit [ITEM]
* After each edit, [ITEM] reverts to Draft — confirm whether this is desired for this app
* Any listed co-author can edit

## Delete [ITEM]
* Any listed co-author can delete
* Deleted [ITEM] retained for 7 days, restorable by Admins (confirm retention period per app)

## CRUD [Taxonomy]
* Consistent behaviour with existing taxonomy management (e.g. Event Types)
* Available to Admin and Sys Admin only (confirm against Permissions Matrix)

## Reactions / Likes — *EXAMPLE (Chronicles), adapt or remove per app*
* At the bottom of a post, show 5 faces: grinning, slightly-smiling, neutral, slightly-frowning, angry
* Signed-in user's default status is neutral, indicated by highlighting the selected icon
* User can change status any time; changing it updates the highlighted icon and the post's stats
* Score = weighted sum (grinning=5, slightly-smiling=4, neutral=3, slightly-frowning=2, angry=1) ÷ number of users in the system
* Display score as 1-decimal value (e.g. 3.2) with the icon matching that value under normal rounding

## Comments — *EXAMPLE (Chronicles), adapt or remove per app*
* Signed-in users can comment on [ITEM]
* Each comment shows: author thumbnail + full name + created date (`dd-MMM-yyyy`), comment text, and actions (Reply | Edit — author only | Delete — author only)
* Comment count wording: "1 comment in 1 thread" / "2 comments in 1 thread" (thread = a top-level comment + its replies)
* New top-level comments appear at the top; oldest at the bottom
* Replies are indented under their parent comment
* Deleting a top-level comment deletes all its replies

## Browsing — *EXAMPLE (Chronicles), adapt or remove per app*
* Taxonomy levels: Category / Subject / Topic
* Replace the [ITEM] index page with a drill-down tree showing item counts per node; clicking a node navigates one level down, ending in a list of [ITEM] at the leaf
* Breadcrumb path is clickable, each segment returning to that level of the tree
* Leaf-level table columns: Title (linked) | Author (icon + name) | Created (`dd-MMM-yyyy`) | Comments | Reaction score

## Toasts — *reusable pattern, worth keeping across apps*
* Implement `#to_toast_label` on [ITEM] (and any other user-facing entity this app introduces, e.g. [Taxonomy]) — see Data Model.
* Create/Update/Delete: call `toast_created`/`toast_updated`/`toast_deleted` from `Toastable` instead of passing `notice:`/`alert:` directly.
  * Update fires a companion Info toast automatically when `to_toast_label` changes (old → new) — no extra wiring needed, just pass `previous_label:`.
  * Delete fires a companion Info toast only if this app has a soft-delete/restore window — pass `info:` with the restore message; omit it otherwise.
* Publish/Unpublish (if this app has a Draft state): Success/Error via `Toastable` on the transition; if a record can sit in Draft for a while, consider a persistent **state-based** Warning toast on its show page while unpublished (see Chronicle's Draft-mode Warning) — this bypasses flash entirely, rendered directly from record state via `shared/_toast`'s `testid:`/`dismissible:` locals.
* Failure toasts: only for actions that redirect with no form to fall back on (e.g. a delete blocked by a dependent-record restriction). Create/Update validation failures should rely on the existing inline `.form-errors` block instead — it lists every failing field, which is more descriptive than a one-line toast repeating a subset of the same information.
* Confirm whether this app needs anything Toasts don't cover yet (a new variant, a different persistence rule) — flag it rather than improvising a parallel notification pattern.

## Filtering — *reusable pattern, worth keeping across apps*
* Toggle between 'Basic' and 'SQL' modes
  * Basic: dropdowns per taxonomy level (each defaulting to 'All X') + Author + Created (Today / This Week / This Month / This Year / Anytime)
  * SQL: free-text field for simple query syntax (JQL-like), for power users
* Result table: same sortable columns as the Browsing leaf-level table

## Left Navbar
Consistent structure with other apps (e.g. Event Tracker, Chronicle) — see rails-conventions'
`references/views.md`, Left nav, for the full `.left-nav-h2`/`.left-nav-h3` shape:
* VIEWS (`.left-nav-h2`)
  * [App Name] (`.left-nav-h3`) → landing page, using the app icon chosen in Design Guidelines
  * [Item plural] (`.left-nav-h3`) → Browse / Filter links
  * My [Item plural] (`.left-nav-h3`) → My Published [Items] / My Draft [Items] (= filtered
    view, author = current user); omit this group entirely if the app has no author-owned
    draft/published state (e.g. Event Tracker)
  * Reference Data (`.left-nav-h3`) — shared header name across apps; links underneath are
    app-specific (e.g. `[Taxonomy]` management link)
* ACTIONS (`.left-nav-h2`, signed-in only)
  * New (`.left-nav-h3`) → Create [ITEM] / Create [Taxonomy entry] (or Write/Add — see Design
    Guidelines' Write/Create/Add convention)
  * Import & Export (`.left-nav-h3`, nested under Actions, not its own top-level section) →
    Download [Item plural] — [formats, e.g. PDF via print, CSV with raw content]; omit this
    group entirely until the app actually has something to import/export
  * A link that doesn't fit "New" or "Import & Export" (e.g. an admin-only "Deleted [Items]"
    restore link) stays loose directly under ACTIONS, ungrouped
* DOCUMENTATION (`.left-nav-h2`)
  * How To (`.left-nav-h3`)
    * User Guide (may be a placeholder until written)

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
*(Log things explicitly instead of burying "add later" notes in prose.)*
* [e.g. Filtering — Basic mode only for v1, SQL mode deferred]
* [e.g. User Guide content]

# OPEN QUESTIONS
*(Running log of unresolved design questions raised during planning.)*
*
