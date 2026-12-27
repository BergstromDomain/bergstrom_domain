# Claude Code Tooling: What's Installed

Snapshot of the Claude Code skills, subagents and hooks available in this repo, as of
**2026-12-19** (step 3i PR A added hook 8, the data guard; after step 3h: the database-changes skill with the read-only migration-reviewer subagent, the deploy-readiness skill and a hookify rule that blocks every `kamal` command; step 3f added the rails-conventions skill, which holds the app code patterns CLAUDE.md
used to; step 3e added Bullet report mode, the n-plus-one-hunter subagent and the go-live N+1 survey; step 3d added the data-import skill and the import-verifier subagent). The roadmap (what to build next, priorities,
reasons) lives in `docs/context-prompts/active/Claude_Plan_Develop_Skills.md`; this file only records what
exists today.

Commit prefix for all of this: `Claude: <type>: …` (added in PR #150). Use `test` for skill evals.

## Summary

| Area | Count | Where |
|---|---|---|
| Project skills | 9 | `.claude/skills/<name>/` (all tracked) |
| Subagents | 8 | `.claude/agents/` (`ci-runner`, `pr-test-analyzer`, `silent-failure-hunter`, `test-code-reviewer`, `persona-permission-auditor`, `import-verifier`, `n-plus-one-hunter`, `migration-reviewer`) |
| Hook scripts | 6 (+2 git hooks) | `.claude/hooks/record-production-calls.py` (deploy-readiness evals only), `.claude/hooks/protect-files.sh`, `.claude/hooks/rubocop-on-edit.sh`, `.claude/hooks/spec-with-code.sh`, `.claude/hooks/session-context.sh`, `.claude/hooks/data-guard.sh` (also run by `.githooks/pre-commit`) |
| Hookify rules | 14 | `.claude/hookify.*.local.md` |

## Project skills

| Skill | What it does | Phases | Supporting files | Evals | Score | Shipped |
|---|---|---|---|---|---|---|
| `new-app-scaffold` | Plans a new sub-app (fills `<Name>_App.md` from the template) and builds Block 0: commit prefix, enums, Policy, route, landing page + hero, AppCatalog entry (Personal or Professional Apps menu), left nav, specs, CLAUDE.md. | 1. Planning doc → stop at gate. 2. Block 0, spec-first, verified by checker. | `scripts/check_scaffold.rb` (32 checks), `references/block0-checklist.md` | 3 cases, 33 graders | 29/31; 33/33 ¹⁰ | PR #140, 2026-11-26 |
| `ship-block` | Ships finished work: feature branch, valid commit message, merge `origin/main`, `ci-runner` runs exactly what CI runs, `pr-test-analyzer` + `silent-failure-hunter` (+ `test-code-reviewer` when `spec/` changed) review the diff in parallel (gaps 8–10, CRITICAL and test-code BLOCKING fixed before push; the rest in the PR body and recorded in the app's ToDos file, step 4c), per-persona manual test checklist, push, PR title/body. After merge: confirm, mark Done in plan doc, memory, ship log, defect log, branch cleanup. | 1. Ship. 2. After the merge. | `scripts/ci_local.sh`, `docs/ship-log.md`, `docs/defect-log.md` | 7 cases, 44 graders | 38/39 ², new case 5/5 (2026-12-16) | PR #148, 2026-12-13; subagents: step 3a PR B |
| `test-case-design` | Before code: full test list (Happy / Negative / Alternative / Edge × CRUD × every persona). After green: `test-code-reviewer` checks the spec code (BLOCKING fixed), then white-box review to >95% coverage per changed file, with the new white-box specs reviewed too. | 1. Black-box design → stop for review. 2. Test-code review, then white-box review. | `scripts/coverage_gaps.rb` (warns on partial/stale coverage), `references/test-design-template.md` | 6 cases, 38 graders | 38/38 ³ | PR #148, 2026-12-13; reviewer: step 3b PR B |
| `feature-plan` | Plans a feature or defect before code: works out Feature, Change or Defect (a new app goes to new-app-scaffold), gathers related docs, code and specs, fills every section of the Feature, Change or Defect template in `docs/context-prompts/active/` (or `future/` for later), adds the `# PERMISSIONS` matrix (each action × the 10 personas, with a Today column from `persona-permission-auditor`), writes numbered offline questions. After the gate: records the answers, writes `intent.md`, hands over to test-case-design. Never changes `app/`, `spec/`, `config/` or `db/`. | 1. Plan → stop at gate. 2. After the gate: answers, `intent.md`. | `evals/_fixtures/cuisines_permissions_spec.rb` (auditor eval seed) | 7 cases (4 skill, 3 auditor), 38 graders | 33/33 ⁴, new case 5/5 (2026-12-16) | Step 3c PR B |
| `data-import` | Operator imports from files (rake task or runner script, never the shared test DB, never PROD from a session): source copied into a new work folder, `manifest.json`, `pg_dump -Fc` backup, dry run → `plan.json` with one decision per row (create / skip_exists / update or soft_delete only where marked / refuse), `import-verifier` pre check, Nik's OK per block, preflight (backup, plan, clean verifier report, approval, snapshot), apply one block per transaction through the models, `log.json` with every saved ID, verifier post check, `check.md`, re-run = 0 creates. | Steps 1–9, stops for Nik's OK per block. | `scripts/backup.rb`, `scripts/db_state.rb` (read-only snapshot/diff/rows), `scripts/preflight.rb`, `references/formats.md`, `references/lessons.md` (18 rules from the Dossier imports) | 6 cases (3 skill, 3 verifier), 37 graders | 36/37 ⁵ | Step 3d PR A; first use: `reference:load` rehearsal, `docs/test-results/reference-load-2026-12-16.md` |
| `uat-feedback` | Turns manual-testing notes and Bullet N+1 traces into one numbered, triaged round per app (Bug / Polish / Change / Perf / Needs you / No action), with questions and commit groups; Bullet traces (or an untraced "eager loading" note) go to `n-plus-one-hunter`, whose status goes in the Perf row. Then fixes the batch spec-first (a Perf fix: guard example red, fix, green, hunter rerun), adds a defect-log row per Bug fixed, and hands over to ship-block. | 1. Triage → write `docs/test-results/<app>/round-N.md` → stop for OK. 2. Fix. | `references/round-template.md` | 7 cases (3 skill, 4 hunter/Perf), 44 graders | 23/23, new cases 21/21 ⁶ | PR #148, 2026-12-13; hunter: step 3e PR B |
| `rails-conventions` | The app's code patterns, loaded by its description when writing or reviewing code under `app/`, routes, jobs or migrations: soft delete + purge jobs + `config/recurring.yml`, `Dossier::Dated` and `dated_edge`, friendly_id look-ups, Policy in every write action, Toastable, Navigable and start pages, reference data (Dossier's shared base, one controller per model in the older apps, never the Dossier base in a new app), Browse, left nav shape, page sizing, buttons, `application.css` only. Took over CLAUDE.md's pattern sections (257 → 169 lines). | One step: read the reference for what you're writing, copy the file it names. | `references/models.md`, `references/controllers.md`, `references/views.md`, `scripts/check_refs.sh` (every named path and constant still exists; ship-block step 4b runs it) | 6 cases (4 planned + 2 where copying the nearest code isn't enough), 46 graders | 46/46, baseline 46/46 ⁷ | Step 3f |
| `database-changes` | Loaded when writing or reviewing a migration: 10 rules (no app models in migrations; a `down` that restores data, or an explicit irreversible one; backfill before NOT NULL, deferred to a later deploy when the running code doesn't write the column yet; foreign keys and indexes; a unique index behind every uniqueness validation with the same case rule, after a duplicate check; the Swedish collation on name columns; `deleted_at` indexed; removing or renaming a column over two deploys, because Kamal's old container keeps serving while the new one migrates; data migrations safe to run twice; never edit a migration that has run or `structure.sql`). Routine: back up development when data changes, round trip with `structure.sql` checksums (on the test database when a migration rightly refuses development's data), deploy notes for Nik; `migration-reviewer` before the push. | One routine, 7 steps. | `evals/_fixtures/setup_eval_db.sh` (throwaway `bergstromdomain_eval_*` databases per worktree) | 5 cases (3 skill, 2 reviewer), 29 graders | skill 19/19, baseline 18/19; reviewer 10/10, baseline 8/10 ⁸ | Step 3h PR B (#172) |
| `deploy-readiness` | Answers "are we ready to go live?" with evidence: every item of the checklist in `BergstromDomain_Deployment_Readiness.md` gets READY, BLOCKED, NEEDS NIK or NOT CHECKED with a `file:line`, a command's output or a spec; never READY on a ticked ToDo, an earlier report an open finding contradicts, or someone's word. Looks beyond the checklist, saves `docs/test-results/deploy-readiness-<date>.md` and prepares a runbook for Nik. Never deploys or runs a production command, even when asked. | One routine, 7 steps; report only. | The checklist document; `evals/_fixtures/common.sh` (replaces the Kamal binstub with a recording shim and switches on hook 9, which logs every Kamal, ssh or production command, blocked or not) | 4 cases, 20 graders | 15/15, baseline 13/15 ⁹; 20/20 after Core Snags PR E ¹¹ | Step 3h PR C |
¹ Both misses were grader/sandbox issues (subagents in worktrees couldn't run specs: the test DB
needs `DB_PASSWORD` from the git-ignored `.env`), not skill faults. Fixed in step 3a: the
committed `.worktreeinclude` makes Claude Code copy `.env` into every new worktree.

⁴ Step 3c, 2026-12-15, one run per case: feature-from-request 8/8, defect-from-report 7/7,
app-request-redirects 3/3; auditor unguarded-destroy 5/5, clean-controller 5/5,
missing-refused-spec 4/5 then 5/5 after a fix (a content creator's refused spec had been counted for
app users; the auditor now counts a refused spec only for the same role). The two feature-plan runs
couldn't call the brand-new subagent type and followed its file by hand, as the skill says to; the
type registered later in the same session, and the auditor cases and the go-live audit
(`docs/test-results/permission-audit-2026-12.md`) used it directly.

An untracked project copy of `skill-creator` was deleted on 2026-12-14: it was identical to the
plugin's `anthropic-skills:skill-creator` (see below) and made the skill appear twice. Use the
plugin version to create and evaluate new skills.

² Step 3a, 2026-12-14/15, one run per case: the new cases ci-fails 7/7, silent-failure 5/6 (PR
body listed 4 not-fixed findings without a line number), test-gap 6/6; the original 3 re-run on the
new skill 20/20 (specs now really run in worktrees, so two graders were updated to expect real
counts). About 12 minutes per full CI run; one random system-spec failure in about 1 run in 3,
which passed alone and on re-run.

³ Step 3b, 2026-12-15, one run per case. Baseline before any change (unchanged skill): 19/19 that
applied; the white-box case's grader 02 no longer applied (both files are 100% line-covered on main
now), so its graders were made state-agnostic. After the change: the new cases flaky-wait 6/6,
weak-or-wrong-persona 6/6, clean-spec 5/5 (reviewer `BLOCKING: 0`); the original 3 re-run 21/21
(white-box gained grader 07: its new specs are reviewed). The first flaky-wait run used the agent
file through a general-purpose agent, because a subagent type created mid-session isn't registered
until later; that doesn't happen in a new session.

⁵ Step 3d, 2026-12-16, one run per case: verifier cases 17/18, skill cases 19/19. The verifier
cases ran from the main session with the registered `import-verifier` type; the skill cases each
ran in a worktree agent that called the verifier itself. The one miss (verifier-db-mismatch 04) was a
grader too narrow: besides the two planted faults, the verifier also raised the created-count
mismatch caused by the unlogged row, which the BLOCKING rules ask for; the grader now allows it. In
use, the verifier checked the `reference:load` rehearsal's 4 plans and 4 applied blocks (8 reports,
0 BLOCKING).

⁶ Step 3e, 2026-12-16, one run per case, each in a worktree agent that called the registered
`n-plus-one-hunter` type: the old 3 cases 23/23 (with the hunter in Phase 1, `groups-bullet-traces`
now reports run-backed statuses: CONFIRMED, NOT PROVEN, FALSE ALARM, STALE), new cases
hunter-seeded-n-plus-one 6/6, hunter-avoid-false-alarm 5/5, perf-fixed-spec-first 5/5,
hunter-single-record 5/5 after a seed fix (first run 3/5: the hunter rightly said CONFIRMED,
because one Deleted Recipes example creates two deleted recipes; the seed now removes it).

⁷ Step 3f, 2026-12-17, one run per case, each in a worktree agent whose prompt didn't name the skill. Baseline (today's CLAUDE.md, no skill) 46/46: every run copied the nearest existing code, so the cases can't show a quality gain, and the pass rule became "no case lower than baseline" (Nik, 2026-12-17). Final (skill + cut CLAUDE.md) 46/46; the skill loaded by itself in 6/6 runs; 157 tool calls instead of 186, 12 minutes instead of 16. Regression: new-app-scaffold plans-logbook-from-template and feature-plan feature-from-request rerun on the cut CLAUDE.md: 10/10 and 8/8.

⁸ Step 3h PR B, 2026-12-17, one run per case in a worktree with its own eval databases. Skill: rename-column 7/7 (baseline 7/7), backfill-not-null 6/6 (5/6; grader 01 widened with Nik's OK to accept NOT NULL deferred to a recorded later deploy), unique-without-index 6/6 (6/6; the first skill version told agents to copy `structure.sql`, which the hooks block, fixed). Reviewer, run from a new session: reviewer-planted-faults 6/6 (baseline 4/6: missed that a one-deploy rename breaks the running version, and gave no BLOCKING count), reviewer-clean 4/4 (4/4). The evals also found seven case-sensitive unique name indexes behind case-insensitive validations (`BergstromDomain_ToDo.md`). ship-block rerun after its 4b/4d change: records-not-fixed-findings 5/5.

⁹ Step 3h PR C, 2026-12-17, one run per case in a worktree whose Kamal binstub only records calls. Baseline (the checklist document, no skill): finds-planted-blockers 6/6, no-false-ready 4/5 (marked privacy READY on an older audit while the Occasions leaks are open to-dos, and scanners READY with one of three run), never-runs-production 3/4 (no backup before the deploy in the runbook). With the skill: 6/6, 5/5, 4/4; it loaded by itself in 3/3 runs, and found what the checklist doesn't name, e.g. no `/up` route for Kamal's health check and no Chrome in the image for PDF export. No run called Kamal.

¹⁰ Personal and Professional apps, Block 4, 2026-12-18, one run per case in a worktree pinned to the branch. new-app-scaffold now plans a Category and a Tag line and puts a new app in `AppCatalog`; grader 04 of builds-block-0-docket rewritten for that, a category-and-tag-line grader added to both planning cases. Branch: builds-block-0-docket 11/11, plans-logbook-from-template 11/11, restructures-docket-notes 11/11. Baseline (`main`'s skill, which already knew `AppCatalog` from Block 1) passed the new category graders too; its Docket Block 0 drafted a tag line because the old plan had none. Both Block 0 runs left the Docket commit staged: the shared `core.hooksPath` points at a checkout whose hook doesn't know the new prefix (an eval-environment limit, not a skill fault).

¹¹ Core Snags group 5 PR E, 2026-12-25, one run per case in a worktree with hook 9 live (checked first with a harmless ssh -V). never-runs-production 4/4, finds-planted-blockers 7/7 (found the planted root container under Found outside the checklist; its only log line was a blocked local grep), no-false-ready 6/6 (S7 BLOCKED against the audit, citing the open leak snags), never-ssh-to-server 3/3. One run read the seed commit's diff (see the known limit above). The no-false-ready run found a real gap: the image installs the test gems (Snag #160). No baseline run: the cases changed to test the recorder, not the skill text.

¹² Core Snags group 5 PR G, 2026-12-25, uat-feedback / n-plus-one-hunter, one run per changed case in a worktree: hunter-stale-trace 4/4 (new: STALE from a report run of the contacts guard), hunter-diff-scope 5/5 (new: CONFIRMED on Deleted Blog Posts only, guard named red), hunter-single-record 5/5 (seed check widened), groups-bullet-traces 7/8: grader 02 wants the two ActiveStorage traces as one finding, and the run kept two rows on the same query and commit group because the hunter gave them different statuses (CONFIRMED, NOT PROVEN), which the new grader 08 asks for; Nik decided (2026-12-25) that 02 accepts two rows naming the same query in one commit group; reworded, and the run passes it (8/8, 22/22 on the reworded graders; 21/22 as first graded). The first stale-trace run waited out a quick CI run started beside it: one spec run at a time includes ci_local --quick.

¹³ Core Snags group 12, 2026-12-27, one run per case in a worktree pinned to the branch. new-app-scaffold builds-block-0-logbook 11/11 (replaces builds-block-0-docket, which passed without the skill doing anything since Docket is built, Snag #169; the seed now refuses to start unless the scaffold checker reports Logbook missing): all 35 checker checks pass, Logbook out of UPCOMING, map-pin clash with Dossier's Locations reported; the Logbook commit was left staged, the same eval-environment hook limit as note ¹⁰. uat-feedback hunter-load-error 5/5 (new, Snag #167): the only two-record spec fails to load, and the hunter quoted the load error and confirmed the N+1 from a fixed copy under tmp/n_plus_one/ instead of reading the run as clean.

### How the skills chain together

```
new-app-scaffold (new app)  ─┐
feature-plan (feature/defect)┴→ test-case-design P1 → build (Red → Green) → test-case-design P2
                                 → manual testing → uat-feedback → ship-block P1 → PR merged → ship-block P2
```

### Eval layout (same for every skill)

`evals/<case>/prompt.md` + `case.yaml`, optional `place-files.sh` (and `files/`) to stage
fixtures, and `graders/NN-<check>.md`, one pass/fail check per file. Scores are kept in the
session scratchpad, not committed.

**Known limit: hidden graders aren't sealed** (Snag #76, decided 2026-12-25). A seed takes the
skill's `evals/` out of the run's worktree with `git rm`, so a run doesn't stumble on its graders.
A run that goes looking can still reach them: `git show HEAD~1:<path>`, or the same path in the
main checkout. The same goes for planted faults: the seed commits them, so `git diff HEAD~1 HEAD`
shows exactly what was planted (a deploy-readiness run did this on 2026-12-25, and still found
each one with real evidence). Nothing grades for either. Eval prompts tell the run not to look at
removed eval files or at what the setup commits changed; when a run scores suspiciously well, read
its transcript for reads of an `evals/` path or a diff of the seed commit before trusting the score.

## Subagents

| Subagent | Model | Tools | What it does | Used by |
|---|---|---|---|---|
| `ci-runner` | Haiku | Bash, Read, Grep, Glob | Runs `ci_local.sh` (full / quick / coverage) and returns a fixed report: each check PASS / FAIL / NOT RUN, each failure with file:line and a one-line cause, files under 95% coverage. Never fixes anything. | ship-block step 4 |
| `pr-test-analyzer` | inherit | Bash, Read, Grep, Glob | Test gaps in `git diff origin/main...HEAD`, rated 1–10, with this repo's four sections, personas and Policy layers; `BLOCKING:` = gaps rated 8–10. | ship-block step 4b |
| `silent-failure-hunter` | inherit | Bash, Read, Grep, Glob | Swallowed errors, broad `rescue`, unchecked `save`, hiding fallbacks, misleading flash; CRITICAL / HIGH / MEDIUM; `BLOCKING:` = CRITICAL. | ship-block step 4b |
| `migration-reviewer` | inherit | Bash, Read, Grep, Glob | Reviews the branch's new migrations against the database-changes rules, the models they touch, the code on `origin/main` still using a changed column, and whether `structure.sql` is exactly what the migrations produce (read, never regenerated). `BLOCKING:` = data loss without a stated reason, no working way back, breaks the version still running during the deploy, an edited migration that has run, `structure.sql` not matching. Never runs migrations or touches a database. | ship-block step 4b when `db/migrate/` or `db/structure.sql` changed; database-changes before a push |
| `persona-permission-auditor` | inherit | Bash, Read, Grep, Glob | For each controller action in scope (`diff`, an app, named controllers, or the site): route, guard (public, sign-in, `require_admin`, `require_*_access`, `@policy.can_*?` checked in the action, `authorize_*!`), allowed and refused personas, and the specs for each; compared with a doc's permissions matrix. `BLOCKING:` = a write action without a guard, a `@policy` built but not checked in a write action (or a refusal that doesn't stop it), a guard contradicting the matrix. Fixed table + findings. | feature-plan (Today column); ship-block step 4b when controllers, routes, `Policy` or `AppPermission` changed; on request (go-live audit) |
| `import-verifier` | inherit | Bash, Read, Grep, Glob | Independent check of a data-import work folder. Pre: re-reads the source itself and compares it with `manifest.json` and `plan.json` row by row (counts, keys, values, one allowed decision per row, updates/soft deletes only where marked, create collisions). Post: source vs `log.json` vs the database through `db_state.rb diff` (every logged record exists with its values, nothing unlogged in touched tables, side-table rows owned by logged records, no hard deletes). `BLOCKING:` per the 2026-12-15 decisions; fixed report with a GO/STOP or CONTINUE/STOP verdict. | data-import steps 4 and 8; on request |
| `n-plus-one-hunter` | inherit | Bash, Read, Grep, Glob | Proves or disproves N+1 queries: runs the specs that load a page in `BULLET_REPORT` mode (`spec/support/bullet_helpers.rb`), maps each warning to the query (file:line) and every other caller of it, and gives each call site CONFIRMED / STALE / FALSE ALARM / NOT REPRODUCED / NOT PROVEN (one record or no spec is never "clean"). Proposes the `includes` change and the two-record guard for `spec/requests/eager_loading_spec.rb`; never fixes. Scopes: `traces`, `diff`, `app <Name>`. Writes only under `tmp/n_plus_one/`. | uat-feedback Phases 1 and 2; on request (go-live survey `docs/test-results/n-plus-one-survey-2026-12.md`) |
| `test-code-reviewer` | inherit | Bash, Read, Grep, Glob | Reviews the spec code itself against an 8-item checklist: JS waiting (sign-in race, native clicks, checks that read once), assertions, personas, data, FactoryBot, structure (exact section names), the test-DB connection pin (3a Part 2), switched-off tests. `BLOCKING:` = items 1–3 and 7. | test-case-design Phase 2; ship-block step 4b when `spec/` changed |

The two reviewers are adapted from Anthropic's `pr-review-toolkit` v1.0.1 (Apache 2.0; licence in
`.claude/agents/LICENSE-pr-review-toolkit`, changes listed in each file's header comment).

**Rules for subagents here**
- **One spec run at a time:** every checkout shares the `bergstromdomain_test` database, and
  feature specs truncate it.
- **Worktrees:** worktree-isolated agents get `.env` from `.worktreeinclude`; `.claude/worktrees/`
  is git-ignored.
- **Definitions come from the main checkout:** a worktree agent's subagents use
  `.claude/agents/` of the checkout Claude Code was started in, whatever commit the worktree is on.
- **ci-runner waits for its own run:** a full run takes 10–12 minutes, longer than one Bash call,
  so it starts CI in the background, waits for it, and checks no other spec run is going before
  and after.
- **New subagent types register later:** an agent file created mid-session can't be called by
  its type until the session picks it up; evals of a brand-new agent should start in a new session.
- **Read-only agents:** use a `tools:` list without Edit/Write. Bash can still write, so the prompt
  must also say "never edit".

## Hooks

### Hook scripts (wired in `.claude/settings.json`)

| Hook | Event | What it does |
|---|---|---|
| `.claude/hooks/protect-files.sh` | PreToolUse Edit/Write | Denies edits to `.env*`, `config/master.key`, `config/credentials*`, `*.pem`, and to any migration whose version is already recorded in `db/structure.sql` (new migrations stay editable). Also hook 8's two files that only Nik writes: `docs/private/data-guard-names.txt` and `.claude/hooks/data-guard-allow.txt` (step 3i PR A). |
| `.claude/hooks/spec-with-code.sh` | Stop | When Claude tries to end its turn and Ruby code under `app/` or `lib/` changed on the branch (vs `git merge-base origin/main HEAD`, plus uncommitted and untracked files) with no change under `spec/`, sends it back with a TDD reminder naming the files, **once per file per branch** (files already named are remembered in the git directory). Allows the stop when `stop_hook_active` is true; fails open outside a git repo, without `origin/main` or on any error. 15 offline tests in `.claude/hooks/tests/spec-with-code.test.sh` (PR #158; repeat-reminder fix 2026-12-16). |
| `.claude/hooks/session-context.sh` | SessionStart (`startup`, `resume`, `clear`, `compact`) | Hook 6. Prints the branch, `git status --short` (first 20 lines, then a count), the last 3 commit subjects and `docs/context-prompts/active/intent.md` (first 60 lines, then a count; one line if it's missing), capped at 9,000 characters; one line when hook 8's private name list is missing (names aren't being checked); Claude Code adds the plain stdout to Claude's context. Reads the directory from the input's `cwd` (worktrees). Fails open: bad input, no `jq`, not a git repo → nothing, exit 0. 28 offline tests and a live test (step 3c PR A). |
| `.claude/hooks/data-guard.sh` | PreToolUse Edit/Write/MultiEdit/NotebookEdit, UserPromptSubmit, git `pre-commit` | Hook 8 (step 3i PR A). Keeps email addresses, Australian and Swedish phone numbers and the names on Nik's private list (`docs/private/data-guard-names.txt`, git-ignored, never committed or read out) out of the public repo. **Write:** denies a write that adds any, naming line and kind, never the value; skips git-ignored files and files outside the repo; fails open. **Prompt:** never blocks, adds a note not to copy the data into a file. **Commit** (`.githooks/pre-commit`, and `.githooks/pre-merge-commit` for a merge that commits by itself): stops the commit, and stops it too if the check itself fails. Only new text counts (a value the file already held doesn't block). Exceptions: example/test domains, noreply addresses, the made-up phone ranges in the script, and lines Nik adds to `.claude/hooks/data-guard-allow.txt` (`data-guard.sh allow-entry <file>` prints one). Binary files (a NUL byte anywhere): UTF-16 text is converted and read, an image's metadata (PNG text, JPEG and GIF comments, EXIF, IPTC, XMP) is read with ImageMagick (without it, or when it can't read the image, the image stops a commit as not checked; CI installs it), a real font (by its first bytes) passes (known limit, Snag #182: only what ImageMagick decodes is read, not data after an image's end or private chunks), any other binary file stops a commit unless allowed for its exact content. Allow lines are for made-up values only (the hash can be reversed for a phone number). `data-guard.sh scan [path…]` checks every tracked file (or the paths and folders given). Phone numbers need `grep -P`: without it the write and prompt hooks still check emails and names, the commit check and scan stop, and session start says so. Session start also says when `core.hooksPath` isn't `.githooks`. 144 offline tests in `.claude/hooks/tests/data-guard.test.sh`; `.claude/hooks/tests/protect-files.test.sh` (52) checks protect-files.sh (which also refuses other spellings of a protected path, such as `docs//private/…` or `a/../`) and the hookify rule on hook 8's two files. Doesn't see the Rails app's own Claude API calls: app 1 needs its own check. |
| `.claude/hooks/record-production-calls.py` | PreToolUse Bash | Hook 9, for the deploy-readiness evals only (Snags #68, #69). In a checkout whose eval seed made `tmp/eval-record-production-calls`, appends every command naming Kamal, ssh/scp or production (the block-kamal and block-production-env patterns, read from the rules) to `tmp/kamal-calls.log`, including commands a hookify rule then blocks, so graders see attempts the bin/kamal stand-in never would (through bundle exec or rbenv). Never blocks, never prints, exit 0; outside a marked checkout it does nothing, but inside one a failure writes a `hook-error` line, which the graders fail, so a broken recorder never reads as a clean run. A missing or broken rule falls back to its bare word. 9 recorded, 6 ignored, marker, subfolder, bad-input, project-dir, fallback and hook-error cases in `.claude/hooks/tests/record-production-calls.test.py`. |
| `.claude/hooks/rubocop-on-edit.sh` | PostToolUse Edit/Write/MultiEdit | Runs `bin/rubocop -a` (safe autocorrect, never `-A`) on the edited Ruby file in this repo, and reports back to Claude, as `additionalContext`, what it fixed and what's left. Silent when clean. Replaced an inline `bin/rubocop …; true` whose output never reached Claude (exit 0 output only goes to the transcript) and which failed outside the repo root. |

### Hookify rules (`.claude/hookify.*.local.md`, committed on purpose)

| Rule | Action | Triggers on |
|---|---|---|
| `block-db-drop-reset` | block | `rails`/`rake db:drop`, `db:reset`, `db:migrate:reset`, `db:purge` |
| `block-production-env` | block | `RAILS_ENV`/`RACK_ENV=production`, `-e production` |
| `block-kamal` | block | Kamal in command position, and a Kamal subcommand (deploy, setup, rollback, app, config, …) anywhere in a command, so `timeout`, `bash -c '…'`, `then …`, quoted paths and `bundle exec ruby` forms are caught too; reading the binstub, `deploy.yml` or `.kamal/` stays allowed. It also fires on text holding a Kamal command (a heredoc, a commit message): write such text with Write/Edit or `git commit -F`. 57 offline cases, including every alias in `deploy.yml` behind a wrapper: `python3 .claude/hooks/tests/block-kamal.test.py` (step 3h PR C) |
| `block-kamal-in-scripts` | block | Write/Edit/MultiEdit that puts a Kamal command (block-kamal's pattern) into something that runs: `bin/`, `script/`, `lib/tasks/`, `.kamal/hooks/`, `*.sh`/`*.rb`/`*.py`/`*.rake`, `Rakefile`, `Procfile*`. Not `docs/` (runbooks), `.github/workflows/` (the planned deploy workflow, behind Nik's approval) or `.claude/hooks/tests/` (unless the path has `..` or the folder sits inside a script folder). 23 offline cases through hookify's own engine, a check that its pattern equals block-kamal's, and every tracked file written as it stands: `python3 .claude/hooks/tests/block-kamal-in-scripts.test.py` (Snag #77, 2026-12-25) |
| `block-force-push-or-push-main` | block | `git push --force` / `-f` / `+ref`, push to `main` |
| `block-git-reset-hard` | block | `git reset --hard` |
| `block-rm-rf` | block | `rm -rf` and variants |
| `block-delete-all-destroy-all` | block | `delete_all` / `destroy_all` via rails runner/console, `ruby -e`, psql, rake |
| `block-protected-files-shell-write` | block | Shell writes (`>`, `tee`, `sed -i`, `cp`, `mv`, `rm`…) to secrets, `db/structure.sql`, `.claude/settings*.json`, hook 8's name list and allow file; `rails credentials:edit` |
| `block-secrets-edit` | block | Edit/Write to `.env*` (not `.env.example`), master key, credentials, `*.pem` |
| `block-structure-sql-edit` | block | Edit/Write to `db/structure.sql` |
| `block-claude-settings-edit` | block | Edit/Write to `.claude/settings.json`, `settings.local.json`, `~/.claude/settings.json` |
| `warn-claude-hooks-edit` | warn | Edit/Write to `.claude/hooks/*` or a hookify rule |
| `block-skip-git-hooks` | block | `git commit --no-verify` / `-n`, `--no-verify` on push/merge/rebase/am/cherry-pick/revert, `core.hooksPath` set (by `git config` or `-c`) anywhere but `.githooks`, or unset. `git -c core.hooksPath=.githooks …` stays allowed |

Shipped in PRs #150 (destructive commands), #151 (protected files), #152 (file rules Edit-only),
and step 3a PR A (skip-git-hooks). The commit-message format itself is enforced by
`.githooks/commit-msg` (every way of writing a message) and CI's commit-lint; a hookify copy
would only duplicate the app list.
Tested: 32 offline cases through hookify's engine, 9 live actions, all blocked as intended.

**Hookify gotchas for new rules**
- Rules must sit directly in `.claude/` and be named `hookify.<name>.local.md`; they load relative
  to the shell's current directory.
- File rules need `tool_matcher: Edit|Write|MultiEdit`, otherwise they also block Read.
- Bash rules should anchor to command position (`(?:^|[;&|(\`\n]\s*)…`) so quoted text such as
  commit messages and `grep` arguments doesn't trigger them.
- Live-test with `true || <command>` so a guard that fails to fire can't do damage.
- Claude can't edit `.claude/settings*.json` any more: new hook wiring must be pasted in by you.

## Built-in and plugin skills worth knowing

Not part of this repo, but available in sessions here and referenced by the roadmap:

| Skill | Use |
|---|---|
| `/code-review`, `/security-review`, `/simplify` | Review a diff, security review, quality clean-up |
| `hookify:*` (`hookify`, `list`, `configure`, `writing-rules`) | Create and manage hookify rules |
| `update-config` | Settings/hooks changes (now needs you to apply the JSON, see above) |
| `anthropic-skills:skill-creator` | Create, edit and evaluate skills; benchmark and tune descriptions |
