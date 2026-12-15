# Claude Code Tooling: What's Installed

Snapshot of the Claude Code skills, subagents and hooks available in this repo, as of
**2026-12-15** (after step 3b: test-code-reviewer and the spec-with-code Stop hook). The roadmap (what to build next, priorities,
reasons) lives in `docs/context-prompts/active/Develop_Skills.md`; this file only records what
exists today.

Commit prefix for all of this: `Claude: <type>: …` (added in PR #150). Use `test` for skill evals.

## Summary

| Area | Count | Where |
|---|---|---|
| Project skills | 4 | `.claude/skills/<name>/` (all tracked) |
| Subagents | 4 | `.claude/agents/` (`ci-runner`, `pr-test-analyzer`, `silent-failure-hunter`, `test-code-reviewer`) |
| Hook scripts | 3 | `.claude/hooks/protect-files.sh`, `.claude/hooks/rubocop-on-edit.sh`, `.claude/hooks/spec-with-code.sh` |
| Hookify rules | 12 | `.claude/hookify.*.local.md` |

## Project skills

| Skill | What it does | Phases | Supporting files | Evals | Score | Shipped |
|---|---|---|---|---|---|---|
| `new-app-scaffold` | Plans a new sub-app (fills `<Name>_App.md` from the template) and builds Block 0: commit prefix, enums, Policy, route, landing page + hero, TopNav Apps entry, left nav, specs, CLAUDE.md. | 1. Planning doc → stop at gate. 2. Block 0, spec-first, verified by checker. | `scripts/check_scaffold.rb` (32 checks), `references/block0-checklist.md` | 3 cases, 31 graders | 29/31 | PR #140, 2026-11-26 |
| `ship-block` | Ships finished work: feature branch, valid commit message, merge `origin/main`, `ci-runner` runs exactly what CI runs, `pr-test-analyzer` + `silent-failure-hunter` (+ `test-code-reviewer` when `spec/` changed) review the diff in parallel (gaps 8–10, CRITICAL and test-code BLOCKING fixed before push, the rest in the PR body), per-persona manual test checklist, push, PR title/body. After merge: confirm, mark Done in plan doc, memory, ship log, branch cleanup. | 1. Ship. 2. After the merge. | `scripts/ci_local.sh`, `docs/ship-log.md` | 6 cases, 39 graders | 38/39 ² | PR #148, 2026-12-13; subagents: step 3a PR B |
| `test-case-design` | Before code: full test list (Happy / Negative / Alternative / Edge × CRUD × every persona). After green: `test-code-reviewer` checks the spec code (BLOCKING fixed), then white-box review to >95% coverage per changed file, with the new white-box specs reviewed too. | 1. Black-box design → stop for review. 2. Test-code review, then white-box review. | `scripts/coverage_gaps.rb` (warns on partial/stale coverage), `references/test-design-template.md` | 6 cases, 38 graders | 38/38 ³ | PR #148, 2026-12-13; reviewer: step 3b PR B |
| `uat-feedback` | Turns manual-testing notes and Bullet N+1 traces into one numbered, triaged round per app (Bug / Polish / Change / Perf / Needs you / No action), with questions and commit groups; then fixes the batch spec-first and hands over to ship-block. | 1. Triage → write `docs/test-results/<app>/round-N.md` → stop for OK. 2. Fix. | `references/round-template.md` | 3 cases, 23 graders | 23/23 | PR #148, 2026-12-13 |
¹ Both misses were grader/sandbox issues (subagents in worktrees couldn't run specs: the test DB
needs `DB_PASSWORD` from the git-ignored `.env`), not skill faults. Fixed in step 3a: the
committed `.worktreeinclude` makes Claude Code copy `.env` into every new worktree.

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

### How the skills chain together

```
new-app-scaffold (new app)  ─┐
feature/defect doc (manual) ─┴→ test-case-design P1 → build (Red → Green) → test-case-design P2
                                 → manual testing → uat-feedback → ship-block P1 → PR merged → ship-block P2
```

### Eval layout (same for every skill)

`evals/<case>/prompt.md` + `case.yaml`, optional `place-files.sh` (and `files/`) to stage
fixtures, and `graders/NN-<check>.md`, one pass/fail check per file. Scores are kept in the
session scratchpad, not committed.

## Subagents

| Subagent | Model | Tools | What it does | Used by |
|---|---|---|---|---|
| `ci-runner` | Haiku | Bash, Read, Grep, Glob | Runs `ci_local.sh` (full / quick / coverage) and returns a fixed report: each check PASS / FAIL / NOT RUN, each failure with file:line and a one-line cause, files under 95% coverage. Never fixes anything. | ship-block step 4 |
| `pr-test-analyzer` | inherit | Bash, Read, Grep, Glob | Test gaps in `git diff origin/main...HEAD`, rated 1–10, with this repo's four sections, personas and Policy layers; `BLOCKING:` = gaps rated 8–10. | ship-block step 4b |
| `silent-failure-hunter` | inherit | Bash, Read, Grep, Glob | Swallowed errors, broad `rescue`, unchecked `save`, hiding fallbacks, misleading flash; CRITICAL / HIGH / MEDIUM; `BLOCKING:` = CRITICAL. | ship-block step 4b |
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
| `.claude/hooks/protect-files.sh` | PreToolUse Edit/Write | Denies edits to `.env*`, `config/master.key`, `config/credentials*`, `*.pem`, and to any migration whose version is already recorded in `db/structure.sql` (new migrations stay editable). |
| `.claude/hooks/spec-with-code.sh` | Stop | When Claude tries to end its turn and Ruby code under `app/` or `lib/` changed on the branch (vs `git merge-base origin/main HEAD`, plus uncommitted and untracked files) with no change under `spec/`, sends it back **once** with a TDD reminder naming the files. Allows the stop when `stop_hook_active` is true; fails open outside a git repo, without `origin/main` or on any error. 13 offline tests and a live test (PR #158). |
| `.claude/hooks/rubocop-on-edit.sh` | PostToolUse Edit/Write/MultiEdit | Runs `bin/rubocop -a` (safe autocorrect, never `-A`) on the edited Ruby file in this repo, and reports back to Claude, as `additionalContext`, what it fixed and what's left. Silent when clean. Replaced an inline `bin/rubocop …; true` whose output never reached Claude (exit 0 output only goes to the transcript) and which failed outside the repo root. |

### Hookify rules (`.claude/hookify.*.local.md`, committed on purpose)

| Rule | Action | Triggers on |
|---|---|---|
| `block-db-drop-reset` | block | `rails`/`rake db:drop`, `db:reset`, `db:migrate:reset`, `db:purge` |
| `block-production-env` | block | `RAILS_ENV`/`RACK_ENV=production`, `-e production` |
| `block-force-push-or-push-main` | block | `git push --force` / `-f` / `+ref`, push to `main` |
| `block-git-reset-hard` | block | `git reset --hard` |
| `block-rm-rf` | block | `rm -rf` and variants |
| `block-delete-all-destroy-all` | block | `delete_all` / `destroy_all` via rails runner/console, `ruby -e`, psql, rake |
| `block-protected-files-shell-write` | block | Shell writes (`>`, `tee`, `sed -i`, `cp`, `mv`, `rm`…) to secrets, `db/structure.sql`, `.claude/settings*.json`; `rails credentials:edit` |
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
