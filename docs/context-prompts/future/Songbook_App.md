> **Starter plan, 2026-12-18.** Written from the landing-page image and its prompt so that Songbook has a
> Category, a Tag line and an image (the rule for "Coming soon" on the home page). Everything below the
> TASK is a first sketch for new-app-scaffold Phase 1 to fill out.

# TASK
* Plan the development of **Songbook**, a songs and lyrics app, to be integrated into BergstromDomain.
* The app should be named **Songbook** and added to 'TopNav >> Personal Apps', sorted alphabetically among existing apps.
* **Technical name:** not reserved yet. Proposal: `Songbook` (commit prefix) and `songbook` (`app_name` value); see Q1.
* **Category:** Personal (Nik, 2026-12-18). In the Personal Apps menu, light theme.
* **Tag line:** Collect the songs you sing together, lyrics and all. (Nik, 2026-12-18)
* **Landing page image:** `docs/design/landing-pages/Songbook_Landingpage_Wide.png` (exists; its prompt is in `App_Landing_Page_Prompts.md`).
* Outline the main development blocks for the app before writing any code.
* **Confirmation gate:** before starting a new development block, summarise what you know so far (decisions made, assumptions carried forward) and ask me to confirm and/or answer any open design questions before progressing. Do not skip ahead to implementation on an unconfirmed block.
* Follow existing project conventions without restating them here: TDD (Red → Green → Refactor), the four-section spec structure (Happy / Negative / Alternative / Edge), the `<App>: <type>: <description>` commit format, and the bundler-audit → brakeman → rubocop → rspec pre-push chain. Flag it explicitly if this app needs an exception to any of these.

---

# APP DESCRIPTION
Songbook collects songs and lyrics to sing together: Swedish student songs, traditional songs,
drinking songs and the jokes and celebrations around them, shared among friends (from the image prompt).
A song has its lyrics, the tune it is sung to and the occasions it belongs to; songs can be gathered into a
songbook for one evening.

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

---

# PERMISSIONS MATRIX
*(Proposal: first sketch from the description; new-app-scaffold Phase 1 confirms it per persona.)*

| Action | Visitor | App User | Content Creator | Admin | Sys Admin |
|---|---|---|---|---|---|
| View unrestricted songs | ✔ | ✔ | ✔ | ✔ | ✔ |
| View contacts-only songs | ✘ | contacts | contacts | ✔ | ✔ |
| Create songs | ✘ | ✘ | ✔ | ✔ | ✔ |
| Edit, delete own songs | ✘ | ✘ | ✔ | ✔ | ✔ |
| Edit, delete others' songs | ✘ | ✘ | ✘ | ✔ | ✔ |
| CRUD reference data | ✘ | ✘ | ✘ | ✔ | ✔ |
| Restore soft-deleted songs | ✘ | ✘ | ✘ | ✔ | ✔ |

* Classification (restricted / contacts / unrestricted) on every record, as in Occasions; AppPermission can narrow a content creator to other apps.

---

# DATA MODEL
*(Proposal: first sketch; settle it before the CRUD blocks.)*
* **Song**: title, lyrics, melody ("sung to the tune of"), author, language, classification, soft delete.
* **SongCategory** (reference data): Student song, Drinking song, Christmas, Birthday, …
* **SongbookEdition**: a chosen, ordered set of songs for an occasion (printable).

---

# DEVELOPMENT BLOCKS
0. Scaffold (new-app-scaffold Block 0): landing page, AppCatalog entry, nav, Policy, specs.
1. Songs: write, show, edit, delete.
2. Browse and search by category, title and lyrics.
3. Editions: choose and order songs for an evening.
4. Print or download an edition (PDF).
5. Reactions and comments.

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
* Audio or sheet music, chords.

# OPEN QUESTIONS
1. **Q-D1** Technical name and commit prefix: `Songbook`? (A new `app_name` enum value, as for every app.)
   A:
2. **Q-B1** Lyrics as plain text or Markdown, and do songs need chords?
   A:
3. **Q-B2** Is a printable songbook for an evening (an edition) part of the first version?
   A:
