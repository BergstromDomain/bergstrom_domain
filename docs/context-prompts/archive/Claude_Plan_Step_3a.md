# Step 3a plan: ship-block + ci-runner, pr-test-analyzer, silent-failure-hunter; hooks 3 and 4

**Done 2026-12-15** (PR A: hooks; PR B: ship-block subagents). Result, from the tooling summary of 2026-12-15:
- **Subagents:** ci-runner (Haiku), and pr-test-analyzer and silent-failure-hunter adapted from `pr-review-toolkit` v1.0.1 (Apache 2.0).
- **Evals:** ci-fails 7/7, silent-failure 5/6, test-gap 6/6; the original 3 cases 20/20. ship-block 38/39 in total.
- **`DB_PASSWORD`:** fixed with a committed `.worktreeinclude`.
- **Hook 4:** `rubocop-on-edit.sh` with `-a`. **Hook 3:** not built, because `.githooks/commit-msg` and CI already check messages; `block-skip-git-hooks` was added instead.
- **Still open:** the measurement log below, for the Dossier R. It's `docs/ship-log.md`; step 3b added two columns to it.
- **Part 2: done 2026-12-15 (PR #157).** Details are at the end of this file, under "Part 2 result".

Written 2026-12-14, for a Claude Code session on the laptop in the `bergstrom_domain` repo. It's based on `Claude_Tooling_Summary.md` (main at `2b5b7e7`, after PR #152), not on reading the repo itself. Check the facts marked **verify** against the repo before building.

## Goal

ship-block stops doing the noisy work in the main conversation.
- **CI run:** it hands the local CI run to a `ci-runner` subagent and gets back a short report.
- **Review before push:** two independent reviewers check the diff, one for test gaps and one for silent failures.
- **Hooks:** a commit-message hook (3) and the RuboCop hook (4) catch problems at the moment they happen, not in CI.

**Done when:**
- ship-block's evals still pass, and new eval cases pass for each new piece.
- The hooks pass offline and live tests.
- Everything is merged with `Claude: <type>:` commits.

## Pieces

| Piece | Type | What it does | Notes |
|---|---|---|---|
| `ci-runner` | Subagent, `.claude/agents/ci-runner.md` | Runs `scripts/ci_local.sh` (exactly what CI runs) and returns a fixed report: each check PASS/FAIL, each failure with file:line and a one-line cause, files under the coverage threshold. Never edits anything | Model: Haiku. Tools: Bash, Read, Grep, Glob (no Edit/Write). Blocker first: see decision 1 |
| `pr-test-analyzer` | Subagent, downloaded | Rates test gaps on the diff 1–10 | From Anthropic's `pr-review-toolkit`. See decision 3 |
| `silent-failure-hunter` | Subagent, downloaded | Finds swallowed errors, empty `rescue`, bad fallbacks | Same plugin |
| ship-block changes | Skill | Phase 1: call `ci-runner` instead of running CI inline; after green, run the two reviewers in parallel; act on findings by the threshold (decision 4); put the rest in the PR body | Keep the existing steps and the per-persona checklist |
| Hook 3: commit-message check | Hookify rule | Blocks `git commit` when the message doesn't match the repo's format (`Main: <type>:`, `Claude: <type>:` …) | **Verify:** take the pattern from the CI commit-lint config, so the hook and CI agree. Anchor to the command position. Decide what to do with `-F` / heredoc messages (decision 5) |
| Hook 4: RuboCop on edit | Inline hook in `settings.json` | Today: `bin/rubocop --format quiet` on each edited `.rb` file, report only | Decision 2. Claude drafts the JSON and you paste it in |

## Decisions (recommendations first)

**Decided 2026-12-14: all five as recommended.**

1. **The `DB_PASSWORD` blocker.** In the skill evals, subagents couldn't run specs because the test database needs `DB_PASSWORD` from `.env`.
   - **Recommended:** first find the real cause. If the eval subagents ran in a worktree (`.claude/worktrees/`), `.env` is git-ignored and simply isn't there. The guard only stops *Claude's tools* from reading or writing `.env`; it can't stop Rails loading it inside `bin/rspec`. If that's the cause, run `ci-runner` in the main checkout, or copy `.env` into worktrees when they're created. Check whether this Claude Code version supports a `.worktreeinclude` file for that.
   - **Alternative:** give the *test* database a password that isn't secret, in a committed `.env.test` or `config/database.yml`, so specs need nothing from `.env`.
   - **Not this:** loosening the `.env` guard.
2. **Hook 4: autocorrect or not.**
   - **Recommended:** add `-a` (safe autocorrects only, never `-A`) and still report what's left. Fewer CI round trips for layout cops.
   - **Watch for:** the file changes under Claude after its edit. Its next Edit can fail with "file modified since read", and Claude then has to re-read the file. If that gets annoying, go back to report only.
3. **How to get the two reviewers.**
   - **Recommended:** read both agent files in the `pr-review-toolkit` plugin. If the licence allows, copy just those two into `.claude/agents/`, with a header line naming the source and version. That way they're pinned, reviewed, committed with the repo, and you can tune them (Rails, RSpec, your personas).
   - **Alternative:** install the whole plugin (`/plugin install pr-review-toolkit@claude-plugins-official`) and use only those two agents. That's quicker, but it isn't pinned and adds four agents you don't use.
4. **What blocks the push.**
   - **Recommended:** fix before push any test gap rated 8–10 and any high-severity silent failure. List everything below that in the PR body under "Review findings (not fixed)", so you decide.
   - **Alternative:** report only, and decide every finding yourself.
5. **Hook 3: messages it can't see.**
   - **Recommended:** check `-m` messages. A `git commit` with `-F`, a heredoc or no message gets a *warning* that the format is checked only in CI. Make ship-block always use `-m`.

## Build order (two PRs)

**PR A: hooks 3 and 4** (`Claude: feat: commit-message and RuboCop hooks`)
1. Read the commit-lint config and write the hookify rule for hook 3. Use `tool_matcher: Bash` and anchor to the command position.
2. Offline tests through hookify's engine:
   - valid messages for each prefix and type;
   - invalid ones: no prefix, wrong type, missing colon;
   - quoted text that must *not* fire: `grep "git commit"`, an `echo`.
3. Live-test behind `true || git commit -m "bad message"`.
4. Hook 4: Claude drafts the new `settings.json` block and you paste it in. Test it on a scratch `.rb` file with one autocorrectable offence and one that isn't.

**PR B: ship-block + the three subagents** (`Claude: feat: ship-block delegates CI and review to subagents`)
1. Settle decision 1, and prove a subagent can run one spec file.
2. Write `ci-runner`, with read-only tools and the fixed report format.
3. Add the two reviewers (decision 3).
4. Change ship-block Phase 1 to: ci-runner → green → both reviewers in parallel → threshold → PR body.
5. Evals (`Claude: test:` commits), as three new cases next to the existing three:
   - **ci-fails:** a seeded RuboCop offence and a failing spec. Expect ci-runner to report both with file:line, and ship-block not to push.
   - **silent-failure:** a seeded `rescue => e; nil`. Expect it to be found and fixed before push (high severity).
   - **test-gap:** a new controller action with no spec. Expect it to be flagged at 8 or above and a spec to be added.
   - Rerun the existing three cases. They must still pass 20/20.
6. Update `Claude_Tooling_Summary.md` (subagents 0 → 3, hooks) and `Develop_Skills.md`.

## Measure it (for the Dossier R)

Start a small log now, for the next 5 blocks shipped. For each one, record:
- the minutes from "start ship-block" to "PR open";
- CI failures after push;
- findings from each reviewer (fixed or not).

Compare with the blocks shipped before 3a: PR #145 onwards, from GitHub's CI history. That gives a measured R, such as "CI failures after push fell from X to Y". It's also the "baseline, pilot, measured gain" method in skill 5 of the plan.

## Prompt for the laptop session

> Read `docs/context-prompts/active/Develop_Skills.md` and the step 3a plan (pasted below). We're doing step 3a: ship-block + ci-runner, pr-test-analyzer and silent-failure-hunter, plus hooks 3 and 4. Start with PR A (hooks), then PR B. Before writing anything, verify the items marked **verify** and decision 1 (the `DB_PASSWORD` blocker), and tell me what you found. My decisions (2026-12-14), all as recommended in the plan:
> 1. `DB_PASSWORD`: find the real cause first (likely the git-ignored `.env` missing in a worktree). Fix it by where `ci-runner` runs, or by copying `.env` into worktrees, or with a test-database password that isn't secret. Don't loosen the `.env` guard.
> 2. Hook 4: add `-a` (safe autocorrects only, never `-A`) and still report what's left. If "file modified since read" errors get annoying, go back to report only.
> 3. Reviewers: read both agent files in `pr-review-toolkit`. If the licence allows, copy only `pr-test-analyzer` and `silent-failure-hunter` into `.claude/agents/`, with a header naming the source and version. Otherwise install the plugin and use only those two.
> 4. Push threshold: fix before push any test gap rated 8–10 and any high-severity silent failure. List the rest in the PR body under "Review findings (not fixed)".
> 5. Hook 3: check `-m` messages. Warn on `-F`, heredoc or editor messages that the format is only checked in CI. ship-block always uses `-m`.
> Use `Claude: <type>:` commits, `test` for evals. Claude can't edit `.claude/settings*.json`: draft the JSON and I'll paste it in.

---

# Part 2: the feature spec that fails randomly

Written 2026-12-15 on ElCapitan, for Claude Code on XUbuntu. **Checked against the repo on GitHub** (main at `8d63f34`, after PR #156). What's still unknown is marked **find out**.

## The problem

During the 3a evals, one spec in the feature run (`rspec spec/features/`, the "rspec system" row in `ci_local.sh`) failed in about 1 full CI run in 3. It passed alone and on a re-run. A full run takes about 12 minutes, so each random failure costs a 12-minute re-run, and CI will run many times in 3b–3j. Random failures also teach people and agents to ignore red CI, the opposite of a quality gate.

**Done when:**
- the failing spec is found, and its cause is fixed in the spec or the code, not hidden;
- it passes 20 times in a row on its own, and in 5 feature runs in a row (about 40 minutes, in the background, one run at a time);
- merged in one PR.

## What the repo already shows

- **No random order.** `config.order = :random` is commented out in `spec/spec_helper.rb`, so specs always run in the same order. There's no seed, and `rspec --bisect` won't help: a spec that fails 1 time in 3 in a fixed order is a timing problem, not an order problem.
- **A known class of failures.** The plan docs have recorded Selenium and headless-Chrome flakiness before, at about 1–2% of `js: true` examples, accepted as "environmental":
  - **The co-author test** in `create_blog_post_spec.rb` fails only under full-suite load (`Feature_-_User_Guide.md`). This is the first suspect.
  - **The Escape and backdrop tests** in `confirm_dialog_spec.rb` (`Feature_-_Collapsible_Navbar.md`).
  - **A sign-in race:** sign-in is a full page reload, so a `visit` straight after it can land on the Sign In page. The shared `sign_in_and_settle` helper retries 3 times with a 10-second wait, and 8 spec files still define their own copy.
  - **Native clicks:** Selenium's native click sometimes sends no event at all, which is why `js_click(testid)` exists.
- **9 specs are switched off with `xit`**, 6 of them `js: true`. For example, `show_settings_spec.rb:215` was switched off for a "JS driver session isolation issue".
- **Few obvious bad waits:** no stray `sleep` (only in polling helpers with a timeout), and 4 `expect(find(…).text).to eq(…)` checks that wait for the element but not its text.
- **Overlapping runs may explain some failures.** Every checkout shares `bergstromdomain_test`. ci-runner only started checking for another spec run in commit `3fd8d87`, near the end of 3a. Some of the 1-in-3 failures may come from eval runs that overlapped before that fix.
- **CI metrics:** CI pushes pass and fail counts per app and spec type to Grafana Cloud. They show which app's feature specs failed in which run, but not the example name.

## Steps

1. **Find which spec it is.** **Find out:** the failing example from the `rspec_features.log` files of the failed 3a eval runs (if the scratchpad still has them), and from GitHub Actions (`gh run list --status failure`, then the log of each failed run). Grafana's counts per app narrow it down. Check each failure's time against commit `3fd8d87`. If all the failures came before it, overlapping runs are the likely cause, and the fix is already in.
2. **Measure, since the order is fixed.** Run `bundle exec rspec spec/features/ --format progress --format json --out tmp/flaky/run-N.json` 5 times, one at a time, in the background. List each example that failed in any run, and how often. That gives the real failure rate per example, not a guess.
3. **Name the cause** for each example that failed, with evidence: the line, the screenshot from `spec/support/failure_artifacts.rb`, and which of these it is:
   - **A check that doesn't wait:** `find(…).text).to eq`, `.value` read once, or `has_content?` inside `expect(…).to be`.
   - **The sign-in race:** a local `sign_in_and_settle` copy, or `sign_in_as` without settling in a `js: true` spec.
   - **A native click that sent nothing:** `click_button`/`click_on` in a `js: true` spec where `js_click` should be used.
   - **An async fetch left running into the next example:** as in the co-author test's Raw/Formatted conversion.
   - **Load:** it fails only under full-suite load, so the wait is too short. Fix what it's waiting for, not the timeout.
   
   Tell Nik the cause before fixing.
4. **Fix the cause** in that spec. Never with `sleep`, longer timeouts, more retries, `xit` or skipping. If the same pattern shows up in the measured failures elsewhere, fix those too. Leave the rest (below) for later.
5. **Prove it:** 20 runs of the file in a row, then 5 feature runs in a row through `ci-runner`, one at a time. 0 failures.
6. **Keep it fixed:** add the pattern to the `test-code-reviewer` checklist (step 3b), and use the real bug as one of its eval cases.
7. **PR:** commit with the prefix of the app the spec belongs to, for example `Blog_Posts: test: …` (as in the earlier fix `Dossier: test: the Credentials collapse spec waits for sign-in…`). Allowed prefixes: `Main`, `Claude`, `Event_Tracker`, `Blog_Posts`, `Recipes`, `Dossier`, `Photo_Album`.

## Not in this part (to-do candidates)

Worth doing, but not needed to fix this failure. Each is small, and 3b's reviewer will flag new cases:
- replace the 8 local `sign_in_and_settle` copies with the shared helper;
- look at the 9 `xit` specs, and fix or delete each one, because a switched-off test proves nothing;
- the 4 `expect(find(…).text).to eq` checks → `expect(page).to have_css(…, text: …)`.

## Measure it (for the Dossier R)

Before: about 1 full run in 3 failed at random (3a evals), and step 2 gives the failure rate per example. After: 0 failures in 5 feature runs and 20 file runs. Time saved: about 12 minutes per avoided re-run. Evidence for skill 4 of the plan (CI/CD quality gates).

## Prompt for Claude Code on XUbuntu

> Read the "Part 2" section of the step 3a plan (pasted below). We're fixing the spec in the feature run that failed in about 1 full CI run in 3 during the 3a evals, and passed alone and on re-run. Spec order is fixed (no random seed), so treat it as a timing problem. First find which example failed, from the 3a eval logs and failed GitHub Actions runs, and check whether those failures came before commit `3fd8d87` (overlapping spec runs). Then run the feature specs 5 times, one at a time in the background, with JSON output, and list every example that failed and how often. Tell me the cause with evidence before you fix anything. Fix the cause, never with `sleep`, longer waits, more retries, `xit` or skipping. Prove it with 20 file runs and 5 feature runs in a row, one spec run at a time. Note the pattern for the `test-code-reviewer` checklist in step 3b. One PR, with the prefix of the app the spec belongs to.

## Part 2 result (2026-12-15, PR #157)

- **Which spec:**
  - **Local failures:** the 3a eval logs had 3 failing full runs out of 13. Each failed a different example: `event_authorization_spec.rb:27` (sent to `/session/new`), `edit_event_spec.rb:101` and `publish_recipe_spec.rb:133` (`RecordNotFound` on `reload`).
  - **CI failures:** GitHub CI showed the same pattern on `main`: `soft_skills_spec.rb:101` (`RecordNotFound`) and `create_event_spec.rb:104` (`ForeignKeyViolation` for a user created earlier in the same example).
  - **Not overlap:** two of the three local failures came after `3fd8d87`, and none of the runs overlapped, so overlapping runs weren't the cause.
- **Cause:** the cause was in the shared spec setup, not in one spec, and none of the five suspects caused it. All the failures are non-JS (rack_test) examples:
  - DatabaseCleaner's `:transaction` strategy opens a **non-joinable** transaction.
  - Rails 8.1 hands such a connection back to the pool at the end of every request (`ConnectionPool::ExecutorHooks`).
  - So after a `visit` or click, the example's next query could run on another pooled connection, such as one left by an earlier JS example's Puma thread, which can't see the example's uncommitted rows.
  - **Proof:** a throwaway probe showed the connection change and the rows disappear.
- **Fix:** `spec/rails_helper.rb` now runs non-JS examples in a transaction on a **pinned** connection (`pin_connection!` / `unpin_connection!`, as Rails' transactional fixtures do). JS examples keep `:truncation`. No sleeps, retries or longer waits.
- **Regression spec:** `spec/features/database_isolation_spec.rb` reproduces the bug every time: before the fix, 3 of its 7 examples fail with the same three errors as the real runs. It also guards the fix across Rails upgrades (`pin_connection!` is `:nodoc:`).
- **Measured:**
  - **Before the fix:** 5 feature runs had 0 failures. A rate of about 1 run in 4 can't be measured in 5 runs, which is why the regression spec is the real proof.
  - **After the fix:** the new spec plus the 5 affected files passed 20 runs in a row. 5 full local CI runs through `ci-runner` were all GREEN: 2230 + 2052 examples, 0 failures.
- **Kept fixed:** the pattern became item 7 of `test-code-reviewer`'s checklist (step 3b) and is **BLOCKING**.
- **The other random failures, checked the same day:**
  - `achievement_star_spec` (`scrollIntoView` on null, CI 2026-11-13) was already fixed by PR #132 37 minutes later.
  - The Credentials collapse spec was already fixed by PR #126.
  - Neither has failed since. Both branches were deleted.
