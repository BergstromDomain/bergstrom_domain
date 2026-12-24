---
name: ship-block
description: Ships a finished block, feature or fix on bergstromdomain.com, and records it after the merge. Before the push it puts the work on a feature branch (never main), commits it with a valid <App>: <type>: <description> message, catches up with origin/main, has the ci-runner subagent run exactly what GitHub CI runs (brakeman, bundler-audit, importmap-audit, data-guard, rubocop, rspec split like CI, commit-lint) with scripts/ci_local.sh, then has the pr-test-analyzer and silent-failure-hunter subagents (plus test-code-reviewer when spec/ changed, persona-permission-auditor when controllers, routes, Policy or AppPermission changed, and migration-reviewer when db/migrate/ or db/structure.sql changed) review the diff in parallel and fixes their blocking findings, records the ones it doesn't fix in the app's ToDos file, handles Brakeman's exit 5 and new advisories as separate Main: build commits, writes a per-persona manual test checklist, pushes, and gives the user a PR title and body to paste. After the user says a PR is merged, it confirms the merge on origin/main, marks the block Done in its planning doc, updates memory, and cleans up the branch. Use this whenever the user says a block/feature/fix is done, "ship it", "push it", "open a PR", "ready for review", "wrap up the block", "run CI locally", pastes a failing CI check, or says "merged" / "PR N merged", even if they don't name this skill. Not for building the feature itself (use test-case-design / new-app-scaffold for that).
---

# Ship Block

Most blocks on this site end the same way: commit, check, push, PR, manual test, merge, record. Each step has a trap that has cost a CI round trip before:

- `.githooks/pre-push` only validates commit messages. It does **not** run the scanners or the specs, so a push that looks fine locally can still fail on GitHub.
- `bin/brakeman` adds `--ensure-latest`, so CI goes red the day a new Brakeman is released, on branches that never touched the Gemfile.
- `bundler-audit --update` pulls new advisories, so a branch that passed yesterday can fail today.
- `gh` can't open PRs with the user's token, and `main` only moves when the user merges in the GitHub UI.
- Plan docs and memory drift if nobody writes "Done" after the merge.

This skill runs the end of a block as one routine, in two phases:

1. **Ship:** branch → commit → catch up with `main` → CI checks (`ci-runner`) → review (`pr-test-analyzer` + `silent-failure-hunter`, + `test-code-reviewer` if `spec/` changed) → record the findings not fixed → manual checklist → push → PR text. Stop and wait for the merge.
2. **After the merge:** confirm the merge → record it in the plan doc and memory → clean up.

Work out the phase from the message. "Done, ship it" or a pasted CI failure is Phase 1; "merged" or "PR 143 merged" is Phase 2.

## Ground rules

- **Never commit to `main`, never force-push, never push `main`.** `git push --force` and pushes to main are denied by settings anyway. To bring a branch up to date, merge `origin/main` into it rather than rebasing.
- **Never switch the user's own checkout to another branch without asking.** They often have uncommitted work there (the `docs/` reorganisation, half-finished Dossier changes). For work on another branch, use a temporary worktree (`git worktree add <scratchpad>/ship-<slug> <branch>`), then remove it.
- **Stage files by name.** Never `git add -A` or `git add .`; unrelated changes stay in the working tree. They can stay there through a merge too, so don't move them aside with `git stash`. The stash stack is shared by every worktree and Claude session, and the user has old entries on it.
- **Report honestly.** A check that couldn't run is "not run", not "passed". Say why, and give the user the command.

## Phase 1: Ship

### 1. Where are we?

```bash
date '+%Y-%m-%d %H:%M'      # start time, for the ship log
git branch --show-current
git status --short
git fetch -q origin
git log --oneline origin/main..HEAD
```

- **On `main` with changes:** create a feature branch first: `git switch -c feature/<app>-<short-slug>`. The working-tree changes come along, and nothing is committed to main.
- **On a feature branch:** carry on.
- Sort the changed files into "this block" and "not this block". If you can't tell whether a file belongs (for example an edited plan doc in `docs/context-prompts/active/`), ask, listing the files.

### 2. Commit

Format: `<App>: <type>: <description>`, at least 10 characters after the type, with **one space** after each colon. The hook also accepts tabs or several spaces, but history uses one space; about 76 older commits have two spaces, so don't copy those.

- **Apps:** read the current list from `APPS=` in `.githooks/commit-msg`, not from memory. Use the app the change belongs to, `Main` for anything cross-cutting (gems, CI, shared layout), and `Claude` for Claude Code tooling under `.claude/` (skills, subagents, hooks, hookify rules, settings).
- **Types:** `feat`, `fix`, `refactor`, `test`, `chore`, `docs`, `style`, `perf`, `build`, `revert`.
- **Description:** what the user gets, in plain words. Match the repo's style: long, specific, semicolon-separated when the commit does several things.
- **Footer:** end with the `Co-Authored-By` line given in the session's attribution instructions.
- **Separate commits for separate reasons.** Gem bumps and CI fixes go in their own `Main: build:` commit, not in the feature commit.

If the hook rejects a message that looks valid, check `git config core.hooksPath`; a worktree may point at another checkout's out-of-date `.githooks`. Commit with `git -c core.hooksPath=.githooks commit …` rather than `--no-verify`.

### 3. Catch up with `origin/main`

```bash
git log --oneline HEAD..origin/main
```

If `main` has moved on (other PRs, Dependabot), merge it in **before** running the checks, so you test what GitHub will test:

```bash
git merge --no-edit origin/main     # the hook rejects git's default "Merge ..." message
git commit -m "Main: chore: merge main (<what came in>) into <branch>"   # if the merge stopped for the message
```

Resolve conflicts by keeping both sides' intent. After merging, `bundle install` if `Gemfile.lock` or `.ruby-version` changed.

### 4. Run CI's checks locally (via the `ci-runner` subagent)

Hand the run to the **`ci-runner`** subagent (`.claude/agents/ci-runner.md`) instead of running it in this conversation: its logs are long, and it returns only a fixed report, with each check PASS / FAIL / NOT RUN and each failure with file:line and a one-line cause.

- Call it with the Agent tool, `subagent_type: "ci-runner"`, **without** worktree isolation: it must check the branch you are on, including your uncommitted fixes. Say which mode you want: full (default), `quick` (no specs), or `coverage` (one `COVERAGE=1` run plus files under 95%).
- **One at a time.** Every checkout shares the `bergstromdomain_test` database, and feature specs truncate it. Never run `ci-runner` while another spec run (yours, an eval's or the user's) is going.
- If the Agent tool isn't available, run the script yourself; it's the same thing:

```bash
bash .claude/skills/ship-block/scripts/ci_local.sh            # everything, split like CI
bash .claude/skills/ship-block/scripts/ci_local.sh --quick    # scanners + lint + commit-lint, no specs
bash .claude/skills/ship-block/scripts/ci_local.sh --coverage # one full rspec run with COVERAGE=1 instead of the split
```

The script runs the same commands as `.github/workflows/ci.yml` and `commit-lint.yml`, in CI's order. Specs need the test database. A worktree gets `.env` (and with it `DB_PASSWORD`) from `.worktreeinclude`; if the database is still unreachable, specs are NOT RUN, not passed, and you hand the user the command.

`ci-runner` never fixes anything. You fix each failure here, then call it again until the report says **GREEN**. How to handle each failure:

| Failure | What it means | What to do |
|---|---|---|
| Brakeman **exit 5** | A newer Brakeman exists (`--ensure-latest`). Not a finding. | Bump Brakeman: see "Bumping a gem" below. Commit `Main: build: bump brakeman to <version>`. Rerun. |
| Brakeman **exit 3** | Real warnings. A newly released Brakeman often adds checks (8.1.1 flagged Ruby 4.0.0's CVE). | Fix the cause. `config/brakeman.ignore` is only for reviewed false positives; never add a real finding to it to go green. If the fix is big (a Ruby upgrade), say so: it belongs in its own `Main: build:` PR, and this branch stays red until that merges. |
| bundler-audit: vulnerabilities | A new advisory against a locked gem. | Bump the gem to the advisory's "Solution" version, in its own `Main: build: bump <gem> to <version> for <advisory>` commit. Only add to `.bundler-audit.yml` if no fixed version exists, and say so. |
| importmap-audit | A JS pin has an advisory. | Update the pin. `config/importmap-audit.yml` holds reviewed ignores (Quill). |
| rubocop | Style offences. | `bin/rubocop -A` on the changed files, review the diff, rerun. |
| rspec | Failing specs. | Fix the code or the spec, test-first as usual. For `js: true` flakiness, use the `js_click` helper and ask the user for the CI "screenshots" artifact before guessing. |
| commit-lint | A commit on the branch has a bad message. | Never rewrite pushed history. If it isn't pushed yet, `git commit --amend` for the last commit; otherwise tell the user. |

**Bumping a gem.** `bundle update <gem> --conservative` on this repo also strips the plain-`ruby` platform entries (nokogiri, commonmarker, rb_sys, mini_portile2, rake-compiler-dock) from `Gemfile.lock`. Run it to learn the new version and checksum, then restore the lock file and change **only** that gem's two lines: the `GEM` spec line and the `CHECKSUMS` line. Run `bundle install`, check that `git diff Gemfile.lock` has exactly those lines, and rerun the checks.

### 4b. Review before push (two to four subagents, in parallel)

Once `ci-runner` reports GREEN, launch the reviewers **in one message** (one Agent call each, so they run in parallel; read-only, no worktree isolation needed):

- **`pr-test-analyzer`:** test gaps in `git diff origin/main...HEAD`, each rated 1–10.
- **`silent-failure-hunter`:** swallowed errors, broad `rescue`, unchecked `save`, hiding fallbacks, each CRITICAL / HIGH / MEDIUM.
- **`test-code-reviewer`**, only when the branch touches `spec/` (`git diff --name-only origin/main...HEAD -- spec` or `git status --short -- spec` lists anything): the spec code itself, against its checklist (waiting, assertions, personas, data, FactoryBot, structure, test-DB connection, switched-off tests). Skip it when test-case-design Phase 2 already ran it on these specs and they haven't changed since.
- **`persona-permission-auditor`**, only when the branch touches `app/controllers/`, `config/routes.rb`, `app/models/policy.rb` or `app/models/app_permission.rb` (`git diff --name-only origin/main...HEAD -- app/controllers config/routes.rb app/models/policy.rb app/models/app_permission.rb`, plus `git status --short` for the same paths): every affected action's route, guard and persona specs (scope `diff`). Pass the block's plan doc so it can compare with the doc's `# PERMISSIONS` / `# PERMISSIONS MATRIX`.
- **`migration-reviewer`**, only when the branch touches `db/migrate/` or `db/structure.sql` (`git diff --name-only origin/main...HEAD -- db/migrate db/structure.sql`, plus `git status --short` for the same paths): each new migration against the database-changes rules (app models, a real way back, the version still running mid-deploy, backfill before NOT NULL, keys, indexes, uniqueness, collation) and whether `structure.sql` is exactly what the migrations produce.

Each report starts with a `BLOCKING:` count. Act on it by this threshold:

| Finding | Action |
|---|---|
| Test gap rated **8–10** | Fix before push: write the spec (Red), then fix the code if the spec fails (Green). |
| Silent failure **CRITICAL** | Fix before push, spec-first where the failure is testable. |
| Test-code finding marked **BLOCKING** (waiting, assertions, personas, test-DB connection) | Fix before push, in the spec, with the fix it names. If a stronger assertion then fails, fix the code. |
| Migration finding marked **BLOCKING** (data loss without a reason or backfill, no working way back, breaks the running version, an edited migration that has run, `structure.sql` not matching) | Fix before push, with a new or corrected migration (never edit one that is on `main`) and the database-changes round trip; `structure.sql` only changes by running it. A two-deploy split leaves the second deploy as a recorded follow-up. |
| Permission finding marked **BLOCKING** (write action without a guard, `@policy` built but not checked, guard contradicting the plan's matrix) | Fix before push, spec-first: a request spec signing in as the refused persona (Gary: no sign-in) that expects the refusal, then the guard. If the code is right and the matrix is wrong, don't change either: ask the user which one is meant. |
| Gap 1–7, silent failure HIGH / MEDIUM, test-code finding not blocking, permission finding LISTED | Don't fix now. Record it (step 4c) and list it under **Review findings (not fixed)** in the PR body, so the user decides. |

- A finding you judge wrong (the reviewer missed an existing spec, say) isn't fixed. List it under "not fixed" with one line on why.
- Commit the fixes on the branch (`<App>: test:` / `<App>: fix:`), call `ci-runner` again (full run, since specs changed), and re-run **only the reviewer whose blocking findings you fixed**. Stop after two review rounds. If anything is still blocking, tell the user rather than looping.
- Keep every report's counts for the PR body and the ship log.
- **rails-conventions references:** run `bash .claude/skills/rails-conventions/scripts/check_refs.sh` (exit 2 means it checked nothing: fix that first; `scripts/test_check_refs.sh` tests the checker itself). If it lists a file, class or constant that this branch renamed or removed, update the skill's reference in the same PR (a `Claude: docs:` commit). It's blocking: a stale reference sends the next session to copy code that isn't there.

### 4c. Record the findings you don't fix

A PR body is forgotten once the PR is merged. Before the push, write every finding you didn't fix into a tracked to-do **on this branch**, so it lands with the PR and is there when the next block starts. Leave out findings you judged wrong (they stay in the PR body, with the reason).

- **Where:** the ToDos file of the app the finding is in, under `docs/context-prompts/active/`: `<Brand>_ToDos.md` (`Chronicle_ToDos.md`, `Occasions_ToDos.md`, `Cookbook_ToDos.md`, `Dossier_ToDos.md`, …), `BergstromDomain_ToDo.md` for `Main`, `Claude_ToDos.md` for `.claude/`. Create the file if it doesn't exist yet, with a one-line header saying what it holds. If the block has its own tracked write-up that already lists the findings (a rehearsal in `docs/test-results/`), add one line pointing to it instead of copying them.
- **Format:** a section `## Review findings not fixed: <branch> (<YYYY-MM-DD>)`, then one line per finding:
  `- [ ] <severity or rating> <file>:<line> (as of <short SHA>): <the finding, one line>. Fix: <suggested fix>. (<reviewer>)`
- **Defect doc as well**, when a finding must be fixed before a known milestone (a PROD run, go-live) or is a HIGH silent failure: copy `docs/context-prompts/templates/Defect_-_TEMPLATE.md` to `active/<Brand>_Defect_<Name>.md` with `Source: Review: <subagent>`, fill its "Review finding" block, and link it from the ToDos line.
- **Commit** it on its own: `<App>: docs: review findings not fixed on <branch> recorded in <file>`.
- The PR body's "Review findings (not fixed)" list ends with `Recorded in <file>`.

When a later PR fixes one of these lines, it deletes the line and adds a row to `docs/defect-log.md` (Phase 2, step 2).

### 4d. User Guide

Ask of every branch: does it change something the User Guide shows or describes? Look at
`git diff --stat origin/main...HEAD` for views, layouts, labels, permissions and new pages. If it
does, update the guide in the same PR:

- **A page that describes it** (`docs/user-guide/<folder>/*.md`: a page, a button label, a
  permission, a step): update the text, and re-take any screenshot that now looks different
  (`GUIDE_SCREENSHOTS=1 bundle exec rspec <the spec that takes it>`: the app's
  `spec/features/<app>/guide_images_spec.rb`, or `spec/features/guide_pages/story_guide_images_spec.rb`
  for the story, filtered with `-e "<persona>"`). Screenshots are taken in the story world
  (`spec/support/guide_story_world.rb`).
- **The top bar** (a new app, an Info page, a menu change): re-take Gary's top-bar screenshots
  (`... story_guide_images_spec.rb -e "Gary Guest"`: the app and Info menus, each app's landing
  page and left nav) and update Chapter 1 (`docs/user-guide/story/01_gary_looks_around.md`), adding
  a new app to "Finding Your Way Around an App".
- **A new feature:** add it to the story chapter of the first persona who can use it
  (`docs/user-guide/story/`), and run `spec/features/guide_pages/story_world_spec.rb`.
- **A new app:** its own `docs/user-guide/<app>/` folder, a `GuidePage` `app_section`, its
  Documentation menu listing its pages, and the folder added to the load step (A4) in
  `BergstromDomain_Deployment_Readiness.md`.
- **A removed page:** add it to `docs/user-guide/retired.yml` (Nik runs `bin/rails guide_pages:retire`).

In the PR body, say which folders changed and that Nik loads them with
`bin/rails guide_pages:load[<folder>]`. If nothing in the guide changes, say "User Guide: no change"
in the PR body, so the question was visibly asked.

### 5. Manual test checklist

CLAUDE.md requires a manual browser test before every PR, and this sandbox can't reach `localhost`. So write a checklist for the user rather than claiming you tested it.

Build it from:

- the block's section in the plan doc;
- the plan's permissions matrix;
- the diff (`git diff --stat origin/main...HEAD`): which routes, pages and left nav links changed.

Group it by persona, from Gary Guest (signed out) up to Sam SysAdmin, and include only personas whose experience changed. Use the format of `docs/UAT_Results.md`, which the user already fills in: one line per thing to try, with a blank result column for `PASS` / `FAILED` / `REWORK` / `BLOCKED`. Lead with the happy path, then permissions (what each persona must *not* see), then edge cases (empty states, long text, soft-deleted records, mobile width).

Keep it to what this block changed; 10–25 lines is typical. Put it in the reply and, if the user wants a file, in `docs/test-results/<app>/<block-slug>.md`. That folder is theirs, so don't commit it unless asked.

### 6. Push and PR text

Push only when step 4 is GREEN and step 4b has no blocking findings left, or when everything still failing is outside this branch's control (say which):

```bash
git push -u origin <branch>
```

Then give the user, ready to paste:

- **Compare link:** `https://github.com/BergstromDomain/bergstrom_domain/pull/new/<branch>`
- **Title:** the main commit's subject. With several commits, use `<App>: <type>: <summary of the block>`.
- **Body:**

```markdown
<One or two sentences: what this block delivers, in the user's words from the plan.>

**What's in it**
- <user-visible change>
- <user-visible change>

**Tests:** <N new/changed examples>; non-feature specs <result>; system specs <result>.

**Checks run locally:** brakeman <result> · bundler-audit <result> · importmap-audit <result> · rubocop <result> · commit-lint <result>

**Review:** pr-test-analyzer <N blocking, all fixed / none> · silent-failure-hunter <N critical, all fixed / none> · test-code-reviewer <N blocking, all fixed / none / not run (no spec changes)> · persona-permission-auditor <N blocking, all fixed / none / not run (no controller, route or Policy changes)> · migration-reviewer <N blocking, all fixed / none / not run (no migrations)>

**Review findings (not fixed)**
- [6] <test gap, file:line, one line>
- HIGH <silent failure, file:line, one line>
- <finding judged wrong: why>

Recorded in `docs/context-prompts/active/<Brand>_ToDos.md`.

**Not done / follow-ups:** <anything deferred, or "None">

🤖 Generated with [Claude Code](https://claude.com/claude-code)
```

Finish with the manual checklist from step 5, then stop. The user merges in GitHub; don't `git pull` main or start the next block until they say it merged.

## Phase 2: After the merge

### 1. Confirm it landed

```bash
git fetch -q origin
git log --oneline --merges -10 origin/main | grep -i "<branch>"
git merge-base --is-ancestor <branch> origin/main && echo merged
```

If it isn't on `origin/main` yet, say so and stop; the user may have merged a different PR.

### 2. Record it

- **Plan doc** (`docs/context-prompts/active/<App>_App.md` or the feature doc): under the block's heading, add `**Done YYYY-MM-DD (PR #N).**` plus a short list of decisions made during the build that differ from the plan. Don't rewrite the user's text.
- **CLAUDE.md "What this is":** update the app's line if the set of built blocks changed ("Blocks 0–8 and 12 are built" → "0–9 and 12"). That's a tracked file, so the change goes in the next branch, or in a small `Main: docs:` PR if nothing else is coming. Ask which.
- **Memory:** update the app's or feature's memory file with the PR number and date, and its line in `MEMORY.md`. Create one only if none exists.
- **Defect log** (`docs/defect-log.md`): one row for each defect this PR fixed: a uat-feedback round's Bugs (uat-feedback may have added them already), a recorded review finding (delete its ToDos line), or a Defect doc (delete the doc: git keeps it). Source `Manual`, `Review: <subagent>`, `CI` or `User`. Tracked, so like the ship log it goes in with the next branch's commits.
- **Ship log** (`docs/ship-log.md`): add one row: date, PR, minutes from Phase 1 step 1 to the push, CI runs that failed on GitHub after the push (ask the user, or count the CI fixes pushed after the first push), each reviewer's findings as `blocking fixed / not fixed` (test-code-reviewer `—` if no spec changed, persona-permission-auditor `—` if no controller, route or Policy change, migration-reviewer `—` if no migration), and how many times the spec-with-code Stop hook sent you back during the block and whether a spec was then written (e.g. `1 (yes)`). It's tracked, so the row goes in with the next branch's commits, like the CLAUDE.md update.
- **Every block is a gate:** say what the next block is, according to the plan doc, and wait for the go-ahead.

### 3. Clean up

- Remove any worktree you created for this branch (`git worktree remove <path>`).
- Delete the local branch with `git branch -d <branch>` (lowercase `-d`, which refuses unmerged work).
- **Don't switch the user's checkout** to `main` or pull. Tell them what to run when they're ready: `git checkout main && git pull`, then `bundle install` if gems or Ruby changed. Mention it if untracked files in their checkout will block the pull, for example an uncommitted copy of a skill that is now tracked on `main`.
