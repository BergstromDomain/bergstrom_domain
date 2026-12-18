> **Starter plan, 2026-12-19.** Written so that AI Governance has a Category, a Tag line and (once Nik
> generates it) an image: the rule for "Coming soon" on the home page. One of five Professional apps, one
> per skill Nik is building towards (Responsible AI governance and AI-adjusted test strategy). Everything below the TASK is a first sketch for
> new-app-scaffold Phase 1 to fill out.

# TASK
* Plan the development of **AI Governance**, an application about responsible AI governance and AI-adjusted test strategy, to be integrated into BergstromDomain.
* The app should be named **AI Governance** and added to 'TopNav >> Professional Apps', sorted alphabetically among existing apps.
* **Technical name:** not reserved yet. Proposal: `AI_Governance` (commit prefix) and `ai_governance` (`app_name` value); see Q-D1.
* **Category:** Professional (Nik, 2026-12-19). In the Professional Apps menu, dark theme.
* **Tag line:** Set the guardrails for using AI in testing, and plan with real gains. (Nik, 2026-12-19)
* **Landing page image:** **missing.** `docs/design/landing-pages/AI_Governance_Landingpage_Wide.png` doesn't exist yet; its prompt is in `App_Landing_Page_Prompts.md` (Professional Coming Soon apps). Until the image exists, AI Governance isn't shown under "Coming soon".
* Outline the main development blocks for the app before writing any code.
* **Confirmation gate:** before starting a new development block, summarise what you know so far (decisions made, assumptions carried forward) and ask me to confirm and/or answer any open design questions before progressing. Do not skip ahead to implementation on an unconfirmed block.
* Follow existing project conventions without restating them here: TDD (Red → Green → Refactor), the four-section spec structure (Happy / Negative / Alternative / Edge), the `<App>: <type>: <description>` commit format, and the bundler-audit → brakeman → rubocop → rspec pre-push chain. Flag it explicitly if this app needs an exception to any of these.

---

# APP DESCRIPTION
AI Governance holds the guardrails and planning tools for using AI responsibly in testing: a one-page
"AI in testing guardrails" policy (data, security, privacy, intellectual property), mappings to NIST AI
RMF (Govern, Map, Measure, Manage), ISO/IEC 42001, the OWASP Top 10 for LLM Applications and the
Australian context (the government's policy for responsible use of AI and the Voluntary AI Safety
Standard), and an AI-adjusted test strategy and estimation template (baseline, pilot, measured gain).

Proposal: documents are versioned and public, so a client or recruiter can read the current policy; the
estimation template takes its productivity numbers from AI-Assisted Testing's pilots.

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
*(Proposal: first sketch. A Professional showcase: recruiters and clients read, Nik writes; new-app-scaffold Phase 1 confirms it per persona.)*

| Action | Visitor | App User | Content Creator | Admin | Sys Admin |
|---|---|---|---|---|---|
| View the landing page and published content | ✔ | ✔ | ✔ | ✔ | ✔ |
| View drafts | ✘ | ✘ | ✘ | ✔ | ✔ |
| Create, edit, delete content | ✘ | ✘ | ? (Q-P1) | ✔ | ✔ |
| Restore soft-deleted content | ✘ | ✘ | ✘ | ✔ | ✔ |

---

# DATA MODEL
*(Proposal: first sketch; settle it before the CRUD blocks.)*
* **Document**: title, kind (policy / template / standard mapping), version, body, classification, soft delete.
* **Control**: framework (NIST AI RMF / ISO/IEC 42001 / OWASP LLM / Australian VAISS), reference, description, how this site meets it.
* **Estimate**: project, baseline effort, AI-adjusted effort, the measured gain it rests on.

---

# DEVELOPMENT BLOCKS
0. Scaffold (new-app-scaffold Block 0): landing page, AppCatalog entry, nav, Policy, specs.
1. Documents: create, show, edit, delete; versions.
2. Framework controls and the site's mapping to them.
3. Estimation template, linked to measured gains.
4. Certifications (CT-GenAI, CT-AI) linked from Dossier credentials.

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
* A self-assessment questionnaire for clients, downloadable policy as Word/PDF.

# OPEN QUESTIONS
1. **Q-D1** Technical name and commit prefix: `AI_Governance` (commit prefix), `ai_governance` (`app_name` value) and route `/ai_governance`? Or a shorter one-word name?
   A:
2. **Q-B1** Are documents public (for clients and recruiters) or shown to signed-in users only?
   A:
3. **Q-B2** Is the estimation template a calculator on the page, or a document to download?
   A:
4. **Q-P1** Who writes content: only you (Admin and above), or Content Creators too?
   A:
