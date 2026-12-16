# Step 3b plan: test-case-design + test-code-reviewer; hook 5

**Done 2026-12-15** (PR A: #158, hook 5; PR B: #159, test-code-reviewer), five days before the 20-Dec due date. Result:
- **Hook 5:** `.claude/hooks/spec-with-code.sh`, wired as a `Stop` hook. 13 offline tests (the plan's 6 plus a new untracked `lib` file, a deleted-only change, a new untracked spec, garbage stdin, the 10-file cap and `cwd` in a subdirectory). Live test: Claude was sent back once, naming `app/models/cuisine.rb`, then allowed to stop. It reads the working directory from the input's `cwd` (the hooks reference's advice), so it works in worktrees.
- **Subagent:** `test-code-reviewer` (model inherit, read-only), with the 8-item checklist in the repo's own terms. **BLOCKING = items 1–3 and 7** (waiting, assertions, personas, test-DB connection pin). Item 7 was made blocking on 2026-12-15, changing decision 2.
- **test-case-design Phase 2:** reviewer → fix BLOCKING → coverage pass, and the specs written in the coverage pass are reviewed too (an addition to the plan). **ship-block step 4b** runs the reviewer when `spec/` changed. `docs/ship-log.md` has the two new columns.
- **Evals:**
  - Baseline, unchanged skill: 19/19 graders that applied. The white-box fixture was out of date (both files 100% line-covered on main), so its graders now accept either state, and it gained grader 07.
  - New cases: flaky-wait 6/6 (9 BLOCKING found, all fixed), weak-or-wrong-persona 6/6 (6 BLOCKING, all fixed), clean-spec 5/5 (BLOCKING 0).
  - The original 3 cases on the changed skill: 21/21. **38/38 in total.**
- **Spec section names (PR #160, extra):** every spec now uses exactly `Happy Path`, `Negative Path`, `Alternative Paths`, `Edge Cases`, with qualifiers in a nested `context`. CLAUDE.md says so, and the reviewer flags other spellings. This also puts about 140 sections back into the Grafana metrics buckets (`lib/rspec_metrics/formatter.rb` matches the exact strings).
- **Learned:**
  - A subagent type created mid-session can't be called until the session registers it, so evaluate a brand-new agent from a new session.
  - The reviewer's one false finding (section-name case) was fixed by making the names exact.
- **Still open:** the measurement columns in `docs/ship-log.md`, filled in over the next 5 shipped blocks, for the Dossier R.

Written 2026-12-15 on ElCapitan, for Claude Code on XUbuntu in the `bergstrom_domain` repo. Due by **20-Dec**. Do it after 3a Part 2 (the random system-spec failure, in `Step_3a_plan.md`), because 3b's evals run specs and the fix gives 3b a real eval case.

**Checked against the repo on GitHub** (main at `8d63f34`, after PR #156). Facts used:
- **Four sections:** Happy path, Negative path, Alternative path, Edge cases (test-case-design and `references/test-design-template.md`).
- **Personas:** Gary Guest, Pat Pending, Sue Suspended, Uno User, Ulrika User, Charlie, Chris and Curtis Content Creator, Adam Admin, Sam SysAdmin (`spec/support/authentication_helpers.rb`).
- **Spec levels:** model, request, feature, and feature with `js: true` (Selenium, headless Chrome). There's no `spec/system`.
- **The repo's own defences against flaky JS specs:** `sign_in_and_settle` (wait for sign-in before `visit`), `js_click(testid)` (Selenium's native click sometimes sends nothing), `data-testid` selectors, and polling helpers with a `Timeout` instead of `sleep`.
- **Agents:** frontmatter `name`, `description`, `tools`, `model` (plus `color` on the reviewers). The other two reviewers use `model: inherit`.
- **Hooks wiring:** `.claude/settings.json` has `PreToolUse` (protect-files) and `PostToolUse` (rubocop-on-edit), and no `Stop` hook yet.
- **Commit prefixes:** `Main`, `Claude`, `Event_Tracker`, `Blog_Posts`, `Recipes`, `Dossier`, `Photo_Album`, checked by `.githooks/commit-msg`, `.githooks/pre-push` and CI's commit-lint.

## Goal

test-case-design already designs the tests before code (Phase 1) and reviews coverage after green (Phase 2). Step 3b adds two things:
- **A second pair of eyes on the test code.** A read-only `test-code-reviewer` subagent checks new and changed specs for the faults AI-written tests often have. It didn't write the specs, so it isn't marking its own work.
- **TDD that Claude can't skip.** Hook 5 stops Claude from ending a turn when it changed code under `app/` but no spec.

**Done when:**
- test-case-design's evals pass, with new cases for the reviewer;
- hook 5 passes offline and live tests;
- everything is merged with `Claude: <type>:` commits.

## Pieces

| Piece | Type | What it does | Notes |
|---|---|---|---|
| `test-code-reviewer` | Subagent, `.claude/agents/test-code-reviewer.md` | Reviews the specs in `git diff origin/main...HEAD` (plus untracked spec files) against a fixed checklist and returns findings with file:line, each marked `BLOCKING:` or not. Never edits | Model: inherit (review needs judgement, as with the other two reviewers). Tools: Bash, Read, Grep, Glob; the prompt also says "never edit" |
| Checklist | In the agent file | 1. **Waiting** (`js: true` specs): `sleep` outside a polling helper; checks that don't wait (`expect(find(…).text).to eq`, `.value` read once, `has_content?` inside `expect(…).to be`); `sign_in_as` or a local copy of `sign_in_and_settle` before a `visit`; native `click_button`/`click_on` where `js_click(testid)` should be used; an async fetch left running into the next example. 2. **Assertions:** none, weak (only the status, only "no error"), or checking the setup, not the result; a happy case without its toast, redirect and content. 3. **Personas:** a name not in `authentication_helpers.rb`; the wrong persona for the permission being tested; a refused persona not tested by URL. 4. **Data:** hard-coded IDs, dates without `travel_to`, values that clash, sorting that depends on ties. 5. **FactoryBot:** `create` where `build` will do; traits that skip Policy. 6. **Structure:** the four sections; the cheapest spec level that proves the case. 7. **The pattern found in 3a Part 2.** 8. **New `xit` or `skip`** without a reason and a to-do | Uses the repo's own words and helpers, so its findings match the skill |
| test-case-design changes | Skill | Phase 2: after green, call `test-code-reviewer`; fix BLOCKING findings; then the existing white-box coverage review (`scripts/coverage_gaps.rb`) | Phase 1 is unchanged |
| ship-block change | Skill | Step 4b: run `test-code-reviewer` next to the two other reviewers, only when the diff touches `spec/` | Decision 1 |
| Hook 5: spec-with-code | Stop hook script, `.claude/hooks/spec-with-code.sh` | When Claude tries to stop: if code under `app/` changed on this branch but nothing under `spec/`, block once with a TDD reminder | Not hookify: a hookify stop rule can't see git state. Decisions 3 and 4. Claude drafts the `settings.json` block and Nik pastes it in |

## Decisions (recommendations first)

**Decided 2026-12-15: all five as recommended.**

1. **Where test-code-reviewer runs.**
   - **Recommended:** in test-case-design Phase 2, and in ship-block step 4b when the diff touches `spec/`. Specs written outside test-case-design (a quick fix, uat-feedback) then still get reviewed before push.
   - **Alternative:** test-case-design only. Cheaper, but misses specs written elsewhere.
2. **What blocks.**
   - **Recommended:** BLOCKING for checklist items 1–3 (waiting, assertions, personas), because they make tests flaky or prove nothing. Items 4–6 are listed, not blocking; ship-block puts them in the PR body under "Review findings (not fixed)", as in 3a.
   - **Alternative:** nothing blocks; Nik decides every finding.
3. **What counts as code for hook 5.**
   - **Recommended:** `app/**/*.rb` and `lib/**/*.rb`. Not views, assets, JavaScript or config: they're covered by feature specs or don't need a spec of their own, and counting them would make the hook nag.
   - **Compared against:** changes since `git merge-base origin/main HEAD`, plus uncommitted and untracked files, so it still works after Claude has committed.
4. **How hard hook 5 pushes.**
   - **Recommended:** block **once**. The Stop input has `stop_hook_active`; when it's true (Claude was already sent back once), let it stop. Claude then either writes the spec or says why none is needed, and Nik sees that. It never traps Claude in a loop.
   - **Fail open:** not a git repo, no `origin/main`, or any error → exit 0 and allow the stop. A reminder hook must never block work by mistake.
5. **The old evals.** test-case-design scored 18/20 because subagents couldn't run specs in worktrees. `.worktreeinclude` fixed that in 3a.
   - **Recommended:** rerun the 3 existing cases first, before any change, to get a clean 20/20 baseline. Then change the skill.

## Build order (two PRs, after 3a Part 2)

**PR A: hook 5** (`Claude: feat: spec-with-code Stop hook`)
1. Write `.claude/hooks/spec-with-code.sh`: read the JSON on stdin; if `stop_hook_active` is true, exit 0; work out the changed files (decision 3); if code changed and no spec did, print `{"decision": "block", "reason": "<TDD reminder naming the changed files>"}`; otherwise exit 0. **Verify** the Stop hook input and output format in the Claude Code hooks docs for the installed version.
2. Offline tests, piping JSON into the script inside a temporary git repo:
   - a model changed, no spec → block, naming the file;
   - a model and its spec changed → allow;
   - only a view or a JavaScript file changed → allow;
   - `stop_hook_active: true` → allow;
   - not a git repo, or no `origin/main` → allow;
   - changes already committed on the branch → still checked.
3. Nik pastes the `Stop` block into `.claude/settings.json`, next to the existing `PostToolUse` block:
   ```json
   "Stop": [
     {
       "hooks": [
         {
           "type": "command",
           "command": "\"$CLAUDE_PROJECT_DIR\"/.claude/hooks/spec-with-code.sh",
           "timeout": 30
         }
       ]
     }
   ]
   ```
   Claude Code checks the final JSON before you save it.
4. Live test on a scratch branch: ask Claude to change one model method without a spec, and check it gets sent back once and then writes the spec.

**PR B: test-case-design + test-code-reviewer** (`Claude: feat: test-case-design hands spec review to test-code-reviewer`)
1. Rerun the 3 existing test-case-design cases unchanged (decision 5). Expect 20/20.
2. Write `test-code-reviewer` with the checklist and a fixed report format, the same shape as the other reviewers (`BLOCKING:` first, then the rest, each with file:line and a one-line why).
3. Change test-case-design Phase 2: reviewer → fix BLOCKING → coverage review.
4. Add the reviewer to ship-block step 4b when `spec/` changed (decision 1).
5. Evals (`Claude: test:` commits), three new cases next to the existing three:
   - **flaky-wait:** a `js: true` feature spec with `sign_in_as` straight before a `visit`, a native `click_button`, and `expect(find(…).text).to eq`. Expect all three as BLOCKING, and the fix to use `sign_in_and_settle`, `js_click` and waiting matchers. Base it on the real pattern from 3a Part 2 if it fits.
   - **weak-or-wrong-persona:** a request spec that asserts only the status, and uses an admin persona to test a member permission. Expect both flagged as BLOCKING and fixed.
   - **clean-spec:** a well-written spec. Expect **no** BLOCKING findings. This checks the reviewer doesn't invent problems.
   - Rerun the existing 3 cases on the changed skill; they must still pass. Rerun ship-block's 6 cases only if step 4b changed, and expect at least the 38/39 from 3a.
6. Update `Claude_Tooling_Summary.md` (subagents 3 → 4, hook scripts 2 → 3) and `Develop_Skills.md`.

## Measure it (for the Dossier R)

Add two columns to the 3a log for the next 5 shipped blocks:
- BLOCKING findings from test-code-reviewer, and how many were fixed before push;
- times hook 5 sent Claude back, and whether a spec was then written.

Together with 3a Part 2's result (random failures from 1 run in 3 to 0), this is evidence for skill 3 (a review checklist for AI-generated test code) and skill 4 (quality gates).

## Prompt for Claude Code on XUbuntu

> Read `docs/context-prompts/active/Develop_Skills.md` and the step 3b plan (pasted below). We're doing step 3b: test-case-design + a new `test-code-reviewer` subagent, plus hook 5 (spec-with-code Stop hook). 3a Part 2 (the random feature-spec failure) should be merged first; if it isn't, stop and tell me. The plan was checked against main at `8d63f34`; tell me if anything has changed since. Start by rerunning the 3 existing test-case-design eval cases unchanged, for a clean baseline. Then PR A (hook 5), then PR B. My decisions (2026-12-15), all as recommended in the plan:
> 1. `test-code-reviewer` runs in test-case-design Phase 2, and in ship-block step 4b when the diff touches `spec/`.
> 2. BLOCKING: checklist items 1–3 (waiting, assertions, personas). The rest goes in the PR body under "Review findings (not fixed)".
> 3. Hook 5 counts `app/**/*.rb` and `lib/**/*.rb` as code, compared against `git merge-base origin/main HEAD` plus uncommitted and untracked files.
> 4. Hook 5 blocks once: allow the stop when `stop_hook_active` is true, and fail open on any error.
> 5. Rerun the 3 existing test-case-design cases unchanged first, for a clean baseline.
> Use `Claude: <type>:` commits, `test` for evals. Claude can't edit `.claude/settings*.json`: draft the JSON and I'll paste it in. One spec run at a time.
