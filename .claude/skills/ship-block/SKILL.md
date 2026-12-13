---
name: ship-block
description: Ships a finished block, feature or fix on bergstromdomain.com, and records it after the merge. Before the push it puts the work on a feature branch (never main), commits it with a valid <App>: <type>: <description> message, catches up with origin/main, runs exactly what GitHub CI runs (brakeman, bundler-audit, importmap-audit, rubocop, rspec split like CI, commit-lint) with scripts/ci_local.sh, handles Brakeman's exit 5 and new advisories as separate Main: build commits, writes a per-persona manual test checklist, pushes, and gives the user a PR title and body to paste. After the user says a PR is merged, it confirms the merge on origin/main, marks the block Done in its planning doc, updates memory, and cleans up the branch. Use this whenever the user says a block/feature/fix is done, "ship it", "push it", "open a PR", "ready for review", "wrap up the block", "run CI locally", pastes a failing CI check, or says "merged" / "PR N merged", even if they don't name this skill. Not for building the feature itself (use test-case-design / new-app-scaffold for that).
---

# Ship Block

Most blocks on this site end the same way: commit, check, push, PR, manual test, merge, record. Each step has a trap that has cost a CI round trip before:

- `.githooks/pre-push` only validates commit messages. It does **not** run the scanners or the specs, so a push that looks fine locally can still fail on GitHub.
- `bin/brakeman` adds `--ensure-latest`, so CI goes red the day a new Brakeman is released, on branches that never touched the Gemfile.
- `bundler-audit --update` pulls new advisories, so a branch that passed yesterday can fail today.
- `gh` can't open PRs with the user's token, and `main` only moves when the user merges in the GitHub UI.
- Plan docs and memory drift if nobody writes "Done" after the merge.

This skill runs the end of a block as one routine, in two phases:

1. **Ship:** branch → commit → catch up with `main` → CI checks → manual checklist → push → PR text. Stop and wait for the merge.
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

### 4. Run CI's checks locally

```bash
bash .claude/skills/ship-block/scripts/ci_local.sh            # everything, split like CI
bash .claude/skills/ship-block/scripts/ci_local.sh --quick    # scanners + lint + commit-lint, no specs
bash .claude/skills/ship-block/scripts/ci_local.sh --coverage # one full rspec run with COVERAGE=1 instead of the split
```

The script runs the same commands as `.github/workflows/ci.yml` and `commit-lint.yml`, in CI's order, and prints a summary table with each exit code and what it means. It exits non-zero if anything failed. Specs need the test database; if the sandbox has no `DB_PASSWORD`, the script marks them NOT RUN instead of failing, and you hand the user the command.

How to handle each failure:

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

### 5. Manual test checklist

CLAUDE.md requires a manual browser test before every PR, and this sandbox can't reach `localhost`. So write a checklist for the user rather than claiming you tested it.

Build it from:

- the block's section in the plan doc;
- the plan's permissions matrix;
- the diff (`git diff --stat origin/main...HEAD`): which routes, pages and left nav links changed.

Group it by persona, from Gary Guest (signed out) up to Sam SysAdmin, and include only personas whose experience changed. Use the format of `docs/UAT_Results.md`, which the user already fills in: one line per thing to try, with a blank result column for `PASS` / `FAILED` / `REWORK` / `BLOCKED`. Lead with the happy path, then permissions (what each persona must *not* see), then edge cases (empty states, long text, soft-deleted records, mobile width).

Keep it to what this block changed; 10–25 lines is typical. Put it in the reply and, if the user wants a file, in `docs/test-results/<app>/<block-slug>.md`. That folder is theirs, so don't commit it unless asked.

### 6. Push and PR text

Push only when step 4 is clean, or when everything still failing is outside this branch's control (say which):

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
- **Every block is a gate:** say what the next block is, according to the plan doc, and wait for the go-ahead.

### 3. Clean up

- Remove any worktree you created for this branch (`git worktree remove <path>`).
- Delete the local branch with `git branch -d <branch>` (lowercase `-d`, which refuses unmerged work).
- **Don't switch the user's checkout** to `main` or pull. Tell them what to run when they're ready: `git checkout main && git pull`, then `bundle install` if gems or Ruby changed. Mention it if untracked files in their checkout will block the pull, for example an uncommitted copy of a skill that is now tracked on `main`.
