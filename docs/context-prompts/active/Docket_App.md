> **How to use this doc:** answer under OPEN QUESTIONS. ⭐ = needed before Block 0. A blank `A:` means "take the Default".

> **Converted to the App template, 2026-12-18.** Every line of the earlier notes is kept: the overview is under
> APP DESCRIPTION, the blocks under DEVELOPMENT BLOCKS. Earlier TASK lines, kept: "Outline the main development
> blocks for developing the app. Before starting a new development block, summarise what you know and ask me to
> confirm and/or answer any design questions before progressing"; "Follow previously TDD methodology with clear
> tests, keeping the test coverage above 95%".

# TASK
* Plan the development of 'Docket', a ToDo app to be integrated into BergstromDomain.
* The app should be named **Docket** and added to 'TopNav >> Personal Apps', sorted alphabetically among existing apps.
* **Technical name:** not reserved yet. Proposal: `Docket` (commit prefix) and `docket` (`app_name` value); see Q1.
* **Category:** Personal (Nik, 2026-12-18). In the Personal Apps menu, light theme.
* **Tag line:** Make to-do lists, share them, and see what's due. (Nik, 2026-12-18)
* **Landing page image:** `docs/design/landing-pages/Docket_Landingpage_Wide.png` (exists; its prompt is in `App_Landing_Page_Prompts.md`).
* Outline the main development blocks for the app before writing any code.
* **Confirmation gate:** before starting a new development block, summarise what you know so far (decisions made, assumptions carried forward) and ask me to confirm and/or answer any open design questions before progressing. Do not skip ahead to implementation on an unconfirmed block.
* Follow existing project conventions without restating them here: TDD (Red → Green → Refactor), the four-section spec structure (Happy / Negative / Alternative / Edge), the `<App>: <type>: <description>` commit format, and the bundler-audit → brakeman → rubocop → rspec pre-push chain. Flag it explicitly if this app needs an exception to any of these.

---

# APP DESCRIPTION
- The app should allow users to
  * Create one or several todo lists
  * Share ownership of todo lists, i.e. have more than one owner with edit permissions
  * List todo lists where the user is the owner (either sole owner or shared owner)
  * Edit todo list where the user is the owner (either sole owner or shared owner)
  * Delete todo list where the user is the owner (either sole owner or shared owner)
  * CRUD items in available todo lists
  * Todo list should contain metadata such as Owner(s), Categories (multi levels), Status, Due dates
  * Filtering by Author/Categories/Date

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
- Use the existing Authentication, Authorisation and Classification (earlier note).
- The app should have it's own landing page and left nav bar (earlier note).

---

# PERMISSIONS MATRIX
*(Proposal: first sketch from the description; new-app-scaffold Phase 1 confirms it per persona.)*

| Action | Visitor | App User | Content Creator | Admin | Sys Admin |
|---|---|---|---|---|---|
| View the landing page (Q-P2) | ✔ | ✔ | ✔ | ✔ | ✔ |
| View todo lists | ✘ | own (owner) | own (owner) | ✔ | ✔ |
| Create a todo list | ✘ | ? (Q-P1) | ✔ | ✔ | ✔ |
| Edit, delete a list they own (sole or shared) | ✘ | ? (Q-P1) | ✔ | ✔ | ✔ |
| CRUD items in a list they own | ✘ | ? (Q-P1) | ✔ | ✔ | ✔ |
| Add another owner | ✘ | ? (Q-P1) | ✔ | ✔ | ✔ |
| CRUD ToDo Category | ✘ | ✘ | ✘ | ✔ | ✔ |
| Restore a deleted list | ✘ | ✘ | ✘ | ✔ | ✔ |

* Owners come from the user's contacts, "similar as Contact Management when adding contacts".

---

# DATA MODEL
*(Proposal: first sketch; settle it before the CRUD blocks.)*
* **TodoList**: title, description, image (Active Storage), category path, status, due date, classification, soft delete (30 days).
* **TodoListOwner**: list, user (join table; at least one owner).
* **TodoItem**: list, title, status (Open / Done), due date, position.
* **TodoCategory** (reference data, Admins): name, icon, parent (three levels: Category › Sub Category › third level, see Q-B2).
* `to_toast_label`: the list's title, the item's title.

---

# DEVELOPMENT BLOCKS
## Block 0: App scaffold (next, 2026-12-18: one of the five Personal apps for the home page ring)
* Commit prefix, enums, Policy, route `/docket`, landing page with the hero image and three About cards,
  AppCatalog entry (Personal, the tag line), Navigable, a left nav with Views and Documentation only, specs.
  No models (new-app-scaffold `references/block0-checklist.md`).

**Done 2026-12-18 (PR #179).** Decisions confirmed at the Block 0 gate:
* Names (Q-D1 Option A): brand, commit prefix `Docket`, enum key `docket`, route `/docket`.
* Icon (Q-B4 Option A): `list-todo`. Landing page public (Q-P2 Option A).
* Category Personal, tag line "Make to-do lists, share them, and see what's due." in `AppCatalog`.
* Left nav: Views (Docket) and Documentation only; no Actions until Block 1 has pages.
* About cards ("A List For Everything", "Share The Load", "See What's Due") are a first draft for Nik to edit.
* Not in `UserAppSetting::LIVE_APPS` until Docket has a setting of its own.

0. Scaffold (new-app-scaffold Block 0): landing page, AppCatalog entry, nav, Policy, specs.

The earlier notes, kept as written:

## Create a todo list
* Title Frame
  * Title 		String			Mandatory
  * Description		Text			Mandatory
  * Todo list Image	Upload image		Optional

* Metadata Frame
  * Category		Dropdown list		Mandatory
  						Categories will be created by Admins, similar to Event Types
  * Sub Category	String			Optional (Mandatory if Sub-Sub Category is used)
  * Sub-Sub Category	String			Optional (Please suggest a better namefor this field)
  * Add Owner		String			Allow the user to search for additional users to add, similar as Contact Management when adding contacts

* Action Frame
  Cancel | Save

## Read a post
*(Copied from Chronicle's plan; see Q-B1.)*
* Title Frame
  * Title 		String			Mandatory
  * Todo Image		Image			If no image, display the Category icon

* Metadata Frame
  * Category/Sub Category/Sub-Sub Category	If Sub Category and Sub-Sub Category are populated
  * Author(s)		String			Comma separated list of Authors
  * Comments Count
  * Likes count

* Blog Post Frame
  * Formatted		Text
  * Like 		Button

* Comments
  * List of comments 	Text

* Action Frame
  Back to Blogs | Edit | Publish/Unpublish | Delete	Edit, Publish/Unpublish and Delete only available on your own blogs. Publish/Unpublish depending on current status

## Edit a post
*(Copied from Chronicle's plan; see Q-B1.)*
* After each edit, the post should be Draft
* Either of the Author's should be able to edit a post

## Delete a ToDo list
* Either of the Owner's should be able to delete a todo list
* Deleted todo list to be stored for 30 days (restorable by admins). Same functionality as for blog posts

## CRUD ToDo Category
* Similar behaviour as for Event Type
* Available for Admin and Sys Admin

Proposed further blocks: List todo lists (own and shared), Todo items (add, tick off, reorder, due dates), Filtering by owner, category and date, Left Navbar, Toasts.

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
* Reminders by email (waits for the PROD mail provider), recurring items, a link from Occasions events.

# OPEN QUESTIONS
## ⭐ Needed before Block 0
**⭐ Q-D1. Technical name, commit prefix and route.**
* **Option A:** the brand everywhere, like Dossier: prefix `Docket`, enum key `docket`, route `/docket`.
* **Option B:** a descriptive technical name: prefix `Todo_Lists`, key `todo_lists`, route `/docket`.

Default: **Option A**: one name is simpler, and Dossier showed it works.

A: Default taken: Option A (Nik, 2026-12-18).

**⭐ Q-B4. App icon** (Lucide, checked free on 2026-12-18 except where noted).
* **Option A:** `list-todo` (a list with tick boxes).
* **Option B:** `clipboard-check`.
* **Option C:** `notebook-pen`. (`list-checks` is taken by Dossier's Edit Selection.)

Default: **Option A**: it reads as "to-do list" at nav size.

A: Default taken: Option A (Nik, 2026-12-18).

**⭐ Q-P2. Is the landing page public?**
* **Option A:** yes, Gary sees it, like every other app's landing page.
* **Option B:** signed-in users only.

Default: **Option A**: the home page carousel links to it, and Gary should land somewhere.

A: Default taken: Option A (Nik, 2026-12-18).

## Later blocks
2. **Q-B1** "Read a post" and "Edit a post" were copied from Chronicle (comments, likes, Publish, Draft after edit). Does a todo list have comments, likes and a Draft/Published state, or none of these?
   A:
3. **Q-B2** A better name for the third category level ("Sub-Sub Category")? Proposal: Category › Area › Topic.
   A:
4. **Q-P1** May app users (Uno) create their own todo lists, or only content creators and up, as in the other apps?
   A:
5. **Q-B3** Status and due date: on the list, on each item, or both?
   A:
