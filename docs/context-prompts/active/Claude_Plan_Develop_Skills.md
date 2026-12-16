# Develop Skills

Claude skills for developing bergstromdomain.com, reviewed against the Google and ChatGPT lists (2026-12-09).

**Approach:** build our own project skills rather than install generic Rails skills. The generic ones overlap each other and with what we already have. They also don't know this repo's rules (Policy/AppPermission, the four-section specs, the named personas, the commit format), so they would pull Claude away from CLAUDE.md, not towards it. Finish the four we have started; save the rest until Dossier is done.

**Priority:** High = do now (already started); Medium = after Dossier; Low = only if a need shows up.

## Skills to build or finish

| Name | Description | Priority | Status | Reasons for adding |
|---|---|---|---|---|
| new-app-scaffold | Plans a new sub-app (fills `<Name>_App.md`) and builds Block 0: enums, Policy, route, landing page, top nav, left nav, specs, CLAUDE.md. | High | **Done**: merged in PR #140 | Ten more apps are planned, and Block 0 is the same checklist every time. |
| ship-block | Ends a block: feature branch, commit message, merge `origin/main`, CI's checks run locally, per-persona manual test checklist, push, PR text; after the merge, records it in the plan doc and memory. | High | **Done:** evaluated 20/20 (2026-12-13), merged in PR #148. Step 3a PR B (2026-12-15, PR #155): ci-runner, pr-test-analyzer and silent-failure-hunter subagents, ship log; evaluated 38/39 over 6 cases. Step 3a Part 2 (PR #157): the random feature-spec failure fixed (pinned test-DB connection). Step 3b (PR #159): runs `test-code-reviewer` in step 4b when `spec/` changed; ship log gained its column and hook 5's | Covers ChatGPT's *Git Workflow* and *Quality Assurance* (RuboCop, Brakeman, bundler-audit, importmap audit, SimpleCov, commit-lint). Every CI round trip it has saved was a check that the pre-push hook doesn't run. |
| test-case-design | Before code: a full test list (Happy / Negative / Alternative / Edge; Create, List, Show, Edit, Delete; every persona from Gary Guest to Sam SysAdmin). After green: a white-box review to more than 95% coverage. | High | **Done:** evaluated 18/20, the misses were grader and sandbox issues (2026-12-13); merged in PR #148. Step 3b (2026-12-15): `test-code-reviewer` subagent in Phase 2 (PR #159; BLOCKING = waiting, assertions, personas, test-DB pin), spec-with-code Stop hook (PR #158); evaluated 38/38 over 6 cases. Spec section names made exact: Happy Path, Negative Path, Alternative Paths, Edge Cases (PR #160) | Covers Google's *TDD* and ChatGPT's *TDD* and *RSpec Standards*, written for this repo's four-section spec structure, personas, FactoryBot and Capybara setup. |
| uat-feedback | Turns a manual-testing round (UAT_Results.md, round-N notes, Bullet warnings) into one triaged, numbered batch of fixes, then fixes it spec-first. | High | **Done:** evaluated 23/23 (2026-12-13); merged in PR #148 | You prefer findings in one batch, not one at a time. Bullet N+1 traces get handled the same way every round. |
| data-import | Imports reviewed source files into an app: unzip into an empty folder, check the manifest, back up the database, dry-run plan with old → new values and decisions, OK per block, apply per block in one transaction through the models (soft delete only), log with record IDs, export, check report. | Medium | **Done (step 3d, 2026-12-16, PRs #163 + #164):** skill (`backup.rb`, read-only `db_state.rb`, `preflight.rb`, `formats.md`, 18 lessons from the Dossier imports) + read-only `import-verifier` subagent; evaluated 36/37 over 6 cases (the miss was a grader, fixed). First use: `reference:load` (`ReferenceDataLoader`, 31 specs) rehearsed on a fresh database, 108 rows + 11 logos, 8 verifier reports with 0 BLOCKING, re-run 0 creates (`docs/test-results/reference-load-2026-12-16.md`). Earlier note: Not started. The Dossier imports of 2026-12-05 and 2026-12-08 are the worked examples (scripts in `~/Documents/Dossier/Import 2026-12-08/scripts/`). | Two Dossier imports have followed this exact routine, and Cookbook's Import Recipes is still pending. A skill keeps the safety rules (backup, dry run, per-block OK, model-level writes, no hard deletes) and the bugs we fixed on the way (the order of operations, engagement dates, titles in names). |
| feature-plan | Fills a Feature or Defect doc from `Feature_-_TEMPLATE.md` / `Defect_-_TEMPLATE.md`: description, permissions matrix, data model changes, blocks and numbered open questions, then stops at the confirmation gate. | Medium | **Done (step 3c, 2026-12-15):** skill + `persona-permission-auditor` subagent + `# PERMISSIONS` in the Feature template + `intent.md` written after the gate; evaluated 33/33 over 6 cases (one fix on the way); go-live audit of the 4 apps in `docs/test-results/permission-audit-2026-12.md`. PR A (`intent.md`, SessionStart hook 6) and PR B, merged together in PR #161 (2026-12-15); ship-block rerun with step 4b 38/39 | new-app-scaffold's Phase 1 does this for apps only. Also covers what *Superpowers* and *Grill Me* are for (plan and specification before code, hidden assumptions surfaced as questions), using our own templates. |
| rails-conventions | The patterns that go deeper than CLAUDE.md: the Dated concern (day/month precision), soft delete and purge jobs, Classifiable and Policy, `friendly_id` look-ups, the shared Browse tree, reference-data controllers, page sizing, button labels, the left nav shape. Loaded on demand. | Medium | Not started | Google #10 and ChatGPT's *Rails Project Conventions*. CLAUDE.md is loaded every session and keeps growing; the detailed patterns belong in a skill that only loads when you're writing app code. |
| blog-and-guide | Writes the blog post for a block (`docs/blog/`, the Red → Green → Refactor story) and the user guide pages (`docs/user-guide/<app>/*.md`, loaded with `guide_pages:load`). | Medium | Not started | ChatGPT's *Documentation*. The blog series and the user guide are written after most blocks and follow fixed formats. |
| database-changes | Rules for migrations on this app: `structure.sql` (not `schema.rb`), the Swedish collation, reversible migrations, indexes and foreign keys, backfills, soft-delete columns, N+1 checks with Bullet, and what to check before PROD. | Low | Not started | ChatGPT's *Database Management*. Worth it before the first PROD deploy, when a bad migration has a real cost. |
| deploy-readiness | Works through `BergstromDomain_Deployment_Readiness.md` and the reference-data checklists (`docs/reference-data/`) before a PROD release. | Low | Not started | A security and health check before going live (the *Rails App Audit* idea), made for this app's own deploy steps. |

## Already covered: no new skill needed

| Name | Description | Priority | Status | Reasons for not adding |
|---|---|---|---|---|
| Code Simplifier (Google #8) | Cleans up changed code without changing behaviour. | — | Built into Claude Code: `/simplify` | Already available. |
| Security Audit (Google #6), Rails Security (ChatGPT) | OWASP Top 10, injection, secrets. | — | Built in: `/security-review`; Brakeman and bundler-audit run in ship-block and CI | Covered by the built-in review plus the CI scanners. |
| Code Review / Rails Second Opinion (ChatGPT) | A second look at a diff. | — | Built in: `/code-review` | Already available. |
| Webapp Testing / Playwright (Google #9) | Browser checks of rendered pages and flows. | — | Capybara system specs with real Chrome; Claude in Chrome for ad-hoc looks | Adding Playwright would be a second browser-test stack next to Capybara. |
| TDD (Google #5) | Red → Green → Refactor loop. | — | test-case-design, the TDD rule in CLAUDE.md, and the spec-with-code Stop hook (step 3b, PR #158): Claude is sent back once if it changed Ruby code under `app/` or `lib/` without a spec | Covered. |
| Project-Local Conventions (Google #10) | The stack and rules for every session. | — | CLAUDE.md, plus rails-conventions above | Covered, with the deeper part planned above. |

## Third-party skills: not adding for now

| Name | Description | Priority | Status | Reasons for not adding |
|---|---|---|---|---|
| Rails Domain Expert (chrishuffman5/domain-expert), Rails Expert, jr-rails-classic | General Rails 7.2–8.1 guidance. | — | Not adding | Generic advice that would compete with CLAUDE.md. Claude already knows Rails 8; what it needs is *this* app's rules. |
| RubyPowers (ChatGPT: TDD, Ruby best practices, Hotwire & Stimulus, Debugging, Rails Upgrades) | A bundle of Ruby and Rails skills. | Low | Not adding | It overlaps with test-case-design and ship-block. The Ruby 4.0.10 upgrade and the gem bumps went fine with ship-block's rules. Hotwire/Stimulus guidance might be worth a look before a front-end-heavy app (Gallery, Meeple). |
| Superpowers (obra/superpowers), Grill Me (mattpocock/skills) | Plan, specify and question assumptions before coding. | — | Not adding | feature-plan and new-app-scaffold's confirmation gate do this, using our own templates. |
| Rails App Audit | A severity-ranked health report (style, tests, security, architecture, performance). | Low | Not adding | Mostly what CI already runs. deploy-readiness covers the before-PROD check. |
| Context7 (upstash/context7) | Up-to-date library docs. It's an MCP server, not a skill. | Low | Not adding | It helps when a gem's API changed after Claude's training. It sends your queries to an outside service, so it would need your OK first. |

**Before installing any third-party skill:** a skill runs with the same permissions as Claude in this repo (shell, files, git), so read all of it first, pin the version you reviewed, and prefer one from a known publisher. None of the third-party names above were checked for this doc; they come from the two lists.

## Next steps

1. ~~Finish the three started skills~~: done 2026-12-13, all three merged in PR #148.
2. ~~Finish Dossier~~: Phase 1 parked 2026-12-13 (PR #147).
   - ~~Steps 3a and 3b (subagents, hooks, the random spec failure)~~: done 2026-12-15, PRs #154–#160. Still open: the ship-log measurements over the next 5 shipped blocks, for the Dossier R.
3. ~~feature-plan~~: done in step 3c (2026-12-15). ~~data-import~~: done in step 3d (2026-12-16). Then, in this order: rails-conventions, blog-and-guide, database-changes, deploy-readiness (before the first PROD deploy).
