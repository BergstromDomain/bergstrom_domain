> **Starter plan, 2026-12-19.** Written so that AI Evaluation has a Category, a Tag line and (once Nik
> generates it) an image: the rule for "Coming soon" on the home page. One of five Professional apps, one
> per skill Nik is building towards (Evaluating LLM and AI systems). Everything below the TASK is a first sketch for
> new-app-scaffold Phase 1 to fill out.

# TASK
* Plan the development of **AI Evaluation**, an application for evaluating LLM and AI systems, to be integrated into BergstromDomain.
* The app should be named **AI Evaluation** and added to 'TopNav >> Professional Apps', sorted alphabetically among existing apps.
* **Technical name:** not reserved yet. Proposal: `AI_Evaluation` (commit prefix) and `ai_evaluation` (`app_name` value); see Q-D1.
* **Category:** Professional (Nik, 2026-12-19). In the Professional Apps menu, dark theme.
* **Tag line:** Measure AI quality with test datasets, metrics and release thresholds. (Nik, 2026-12-19)
* **Landing page image:** **missing.** `docs/design/landing-pages/AI_Evaluation_Landingpage_Wide.png` doesn't exist yet; its prompt is in `App_Landing_Page_Prompts.md` (Professional Coming Soon apps). Until the image exists, AI Evaluation isn't shown under "Coming soon".
* Outline the main development blocks for the app before writing any code.
* **Confirmation gate:** before starting a new development block, summarise what you know so far (decisions made, assumptions carried forward) and ask me to confirm and/or answer any open design questions before progressing. Do not skip ahead to implementation on an unconfirmed block.
* Follow existing project conventions without restating them here: TDD (Red → Green → Refactor), the four-section spec structure (Happy / Negative / Alternative / Edge), the `<App>: <type>: <description>` commit format, and the bundler-audit → brakeman → rubocop → rspec pre-push chain. Flag it explicitly if this app needs an exception to any of these.

---

# APP DESCRIPTION
AI Evaluation shows how an AI feature is tested before and after release. It holds evaluation
datasets (inputs with expected behaviour), the metrics run against them (deterministic checks,
LLM-as-judge rubrics, RAG metrics such as faithfulness, answer relevance and context precision), the pass
thresholds and regression baselines that gate a release, red-teaming results (prompt injection,
jailbreaks, data leakage) and production monitoring. Each run is recorded, so a visitor can see a
feature's quality over time and why a release was held back.

Proposal: the first evaluated feature is an AI feature inside BergstromDomain, with its suite run in CI
(Promptfoo for evals and red-teaming; DeepEval or Ragas for metrics; LangSmith or Langfuse for tracing).
The statistics angle (sampling, control limits) is the distinctive part: show thresholds as control
charts, not single numbers.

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
* **EvalSuite**: name, the AI feature under test, description, owner, classification, soft delete.
* **EvalCase**: suite, input, expected behaviour or reference answer, tags (adversarial, RAG, regression).
* **Metric**: name, kind (deterministic / LLM-as-judge / RAG), threshold, direction.
* **EvalRun**: suite, version or commit, date, result per metric, pass/fail against thresholds, source (CI / manual).

---

# DEVELOPMENT BLOCKS
0. Scaffold (new-app-scaffold Block 0): landing page, AppCatalog entry, nav, Policy, specs.
1. Eval suites and cases: create, show, edit, delete.
2. Metrics and thresholds.
3. Runs: import results from CI (Promptfoo / DeepEval output), pass/fail per threshold.
4. Trends: control chart per metric across runs.
5. Red-teaming: adversarial cases and their results.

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
* Live production monitoring dashboards, a public eval leaderboard.

# OPEN QUESTIONS
1. **Q-D1** Technical name and commit prefix: `AI_Evaluation` (commit prefix), `ai_evaluation` (`app_name` value) and route `/ai_evaluation`? Or a shorter one-word name?
   A:
2. **Q-B1** Which AI feature is evaluated first: one inside BergstromDomain (which?), or a demo feature built for it?
   A:
3. **Q-B2** Are run results imported from CI output files, or posted by the pipeline to an API?
   A:
4. **Q-P1** Who writes content: only you (Admin and above), or Content Creators too?
   A:
