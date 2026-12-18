> **How to use this doc:** answer under OPEN QUESTIONS. ⭐ = needed before Block 0. A blank `A:` means "take the Default".

> **Draft, 2026-12-16; converted to the App template 2026-12-18.** A first plan for an app where people report
> defects on bergstromdomain.com, to look at later. new-app-scaffold Phase 1 turns it into the full plan; the
> open questions at the end come first. Until Snag exists, defects use `templates/Defect_-_TEMPLATE.md` and
> `docs/defect-log.md`.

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
Anyone signed in can report a snag on any page of the site: what they did, what they expected, what
happened, with a screenshot. The report knows which app and page it came from. Admins triage it
(Bug / Polish / Change / Won't fix), link it to the PR that fixes it, and the reporter sees the status.

Later, the same list can hold the two other sources of defects that today live in documents:
* **Manual testing** by the site owner (now `docs/UAT_Results.md` and `docs/test-results/<app>/round-N.md`);
* **Review findings** from the subagents (now the PR body's "Review findings (not fixed)").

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
*(First sketch.)*

| Action | Visitor | App User | Content Creator | Admin | Sys Admin |
|---|---|---|---|---|---|
| View the landing page (Q-S3) | ✔ | ✔ | ✔ | ✔ | ✔ |
| Report a snag | ✘ (sign in) | ✔ | ✔ | ✔ | ✔ |
| See own reports and their status | ✘ | ✔ | ✔ | ✔ | ✔ |
| See everyone's reports | ✘ | ✘ | ✘ | ✔ | ✔ |
| Triage, change status, link a PR | ✘ | ✘ | ✘ | ✔ | ✔ |
| Delete (soft) | ✘ | ✘ | ✘ | ✔ | ✔ |

---

# DATA MODEL
*(Proposal: first sketch; settle it before the CRUD blocks.)*
* **Snag**: reporter, app (`app_name`), page URL, title, steps, expected, actual, screenshot,
  severity (Blocker / Major / Minor / Cosmetic), kind (Bug / Polish / Change), status
  (New / Triaged / Fixed / Won't fix / Duplicate), source (User / Manual testing / Review: subagent),
  fixed_in (PR), soft delete.
* **SnagComment**: or reuse the polymorphic `Comment` (Commentable).

---

# DEVELOPMENT BLOCKS
## Block 0: App scaffold (next, 2026-12-18: one of the five Personal apps for the home page ring)
* As for every app (new-app-scaffold `references/block0-checklist.md`); no models.

**Done 2026-12-19 (PR #180).** Decisions confirmed at the Block 0 gate:
* Names (Q-S1 Option A): brand, commit prefix `Snag`, enum key `snag`, route `/snag`.
* Icon (Q-S2): `bug`. Landing page public (Q-S3 Option A).
* Category Personal, tag line "Report what's wrong with the site and follow it to a fix." in `AppCatalog`.
* Hero image: `Snag_Landingpage_Wide.png` copied to `app/assets/images/snag-hero.png`.
* Left nav: Views (Snag) and Documentation only; no Actions until Block 1 has pages.
* About cards ("Spotted Something Wrong?", "Follow It To A Fix", "A Better Site For Everyone") are a first draft for Nik to edit.
* Not in `UserAppSetting::LIVE_APPS` until Snag has a setting of its own.

0. Scaffold (new-app-scaffold Block 0).
1. Report a snag: a "Report a snag" link in the footer or top bar that carries the current page and app.
2. My snags: the reporter's list and status.
3. Triage: the admins' list, filters by app, status and severity; status changes with a toast to the reporter.
4. Fix link: `fixed_in` PR, and "Fixed" shown to the reporter.
5. Import: today's defect log and UAT rounds, and ship-block's not-fixed review findings.
6. Metrics: open defects per app, time to fix, and the change failure rate for DORA Metrics.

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
* Email notifications (waits for the PROD mail provider), public roadmap, voting, a GitHub issues sync.

# OPEN QUESTIONS
## ⭐ Needed before Block 0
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

## Later blocks
1. Technical name and commit prefix: `Defects`? (Needs a new `app_name` enum value, as every app does.)
2. Is it its own app in the Personal Apps menu, or a site-wide feature in the footer plus an admin page? (If it is an app, it is Personal: see Category above.)
3. May guests (Gary) report, with a captcha, or signed-in users only?
4. Does a reporter see other people's reports (to avoid duplicates), or only their own?
5. Do manual-testing and review findings move into Snag (step 5), or stay in documents?
6. Screenshots: uploaded by the reporter, or captured by the page?
