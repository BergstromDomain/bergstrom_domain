> **Starter plan, 2026-12-18.** Written from the landing-page image and its prompt so that Meeple has a
> Category, a Tag line and an image (the rule for "Coming soon" on the home page). Everything below the
> TASK is a first sketch for new-app-scaffold Phase 1 to fill out.

# TASK
* Plan the development of **Meeple**, a personal board game collection and play log app, to be integrated into BergstromDomain.
* The app should be named **Meeple** and added to 'TopNav >> Personal Apps', sorted alphabetically among existing apps.
* **Technical name:** not reserved yet. Proposal: `Meeple` (commit prefix) and `meeple` (`app_name` value); see Q1.
* **Category:** Personal (Nik, 2026-12-18). In the Personal Apps menu, light theme.
* **Tag line:** Track the board games you own, play, and love. (Nik, 2026-12-18)
* **Landing page image:** `docs/design/landing-pages/Meeple_Landingpage_Wide.png` (exists; its prompt is in `App_Landing_Page_Prompts.md`).
* Outline the main development blocks for the app before writing any code.
* **Confirmation gate:** before starting a new development block, summarise what you know so far (decisions made, assumptions carried forward) and ask me to confirm and/or answer any open design questions before progressing. Do not skip ahead to implementation on an unconfirmed block.
* Follow existing project conventions without restating them here: TDD (Red → Green → Refactor), the four-section spec structure (Happy / Negative / Alternative / Edge), the `<App>: <type>: <description>` commit format, and the bundler-audit → brakeman → rubocop → rspec pre-push chain. Flag it explicitly if this app needs an exception to any of these.

---

# APP DESCRIPTION
Meeple keeps track of board games: the ones you own, the ones you've played and how you rated them.
It records plays (who played, who won) and helps you discover and remember favourite games (collecting
and playing, social and playful: from the image prompt).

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
| View unrestricted games | ✔ | ✔ | ✔ | ✔ | ✔ |
| View contacts-only games | ✘ | contacts | contacts | ✔ | ✔ |
| Create games | ✘ | ✘ | ✔ | ✔ | ✔ |
| Edit, delete own games | ✘ | ✘ | ✔ | ✔ | ✔ |
| Edit, delete others' games | ✘ | ✘ | ✘ | ✔ | ✔ |
| CRUD reference data | ✘ | ✘ | ✘ | ✔ | ✔ |
| Restore soft-deleted games | ✘ | ✘ | ✘ | ✔ | ✔ |

* Classification (restricted / contacts / unrestricted) on every record, as in Occasions; AppPermission can narrow a content creator to other apps.

---

# DATA MODEL
*(Proposal: first sketch; settle it before the CRUD blocks.)*
* **Game**: name, publisher, players (min/max), playing time, image, notes.
* **OwnedGame**: owner, game, acquired date.
* **Play**: game, date, players (People or users), winner, scores, notes.
* **Rating**: user, game, score (or reuse Likes).
* **Mechanic / Category** (reference data).

---

# DEVELOPMENT BLOCKS
0. Scaffold (new-app-scaffold Block 0): landing page, AppCatalog entry, nav, Policy, specs.
1. Games: create, show, edit, delete.
2. My collection: owned games, browse and filter.
3. Plays: log a play with players and winner.
4. Ratings and favourites.
5. Statistics: most played, win rates.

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
* Import from BoardGameGeek, wishlists, lending games to friends.

# OPEN QUESTIONS
1. **Q-D1** Technical name and commit prefix: `Meeple`? (A new `app_name` enum value, as for every app.)
   A:
2. **Q-D2** Is a Game shared site-wide (one catalogue everyone adds to), or does each user keep their own?
   A:
3. **Q-B1** Import game details from BoardGameGeek, or typed in only?
   A:
