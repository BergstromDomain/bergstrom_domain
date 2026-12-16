#!/bin/bash
# .claude/hooks/spec-with-code.sh
#
# Stop hook. When Claude is about to end its turn, checks whether Ruby code under app/ or lib/
# changed on this branch without any change under spec/. If so, it sends Claude back ONCE
# with a TDD reminder naming the files: Claude then writes the spec, or says why none is
# needed, and the user sees which.
#
# "Changed" means compared with `git merge-base origin/main HEAD`, plus uncommitted and
# untracked files, so it still works after Claude has committed.
# Only app/**/*.rb and lib/**/*.rb count as code: views, assets, JavaScript and config are
# covered by feature specs or need no spec of their own.
#
# Blocks once per file per branch: when stop_hook_active is true (Claude was already sent back) it
# allows the stop, and every file it names is remembered (in the git directory, per worktree:
# `git rev-parse --git-path claude-spec-with-code`, one "<branch><TAB><file>" line each), so a later
# turn on the same branch isn't sent back for the same file again. A new file is still caught.
# Fails open: not a git repo, no origin/main, missing jq, or any other error -> allow the stop.

set -u
trap 'exit 0' ERR

INPUT=$(cat) || exit 0
command -v jq >/dev/null 2>&1 || exit 0

ACTIVE=$(printf '%s' "$INPUT" | jq -r '.stop_hook_active // false' 2>/dev/null) || exit 0
[[ "$ACTIVE" == "true" ]] && exit 0

# Where Claude is working (a worktree, or a subdirectory), else the project dir; then the repo root,
# so every path below is relative to it.
DIR=$(printf '%s' "$INPUT" | jq -r '.cwd // empty' 2>/dev/null)
[[ -n "$DIR" ]] || DIR="${CLAUDE_PROJECT_DIR:-$(pwd)}"
cd "$DIR" 2>/dev/null || exit 0
TOP=$(git rev-parse --show-toplevel 2>/dev/null) || exit 0
cd "$TOP" || exit 0
BASE=$(git merge-base origin/main HEAD 2>/dev/null) || exit 0
[[ -n "$BASE" ]] || exit 0

# Added, copied, modified or renamed since the branch point (committed or not), plus untracked.
# Deleted files are left out: removing code needs no new spec.
CHANGED=$(
  {
    git diff --name-only --diff-filter=ACMR "$BASE" -- 2>/dev/null
    git ls-files --others --exclude-standard 2>/dev/null
  } | sort -u
) || exit 0

CODE=$(printf '%s\n' "$CHANGED" | grep -E '^(app|lib)/.+\.rb$' || true)
SPECS=$(printf '%s\n' "$CHANGED" | grep -E '^spec/' || true)

[[ -z "$CODE" ]] && exit 0
[[ -n "$SPECS" ]] && exit 0

# Leave out the files already named on this branch.
BRANCH=$(git rev-parse --abbrev-ref HEAD 2>/dev/null) || exit 0
SEEN_FILE=$(git rev-parse --git-path claude-spec-with-code 2>/dev/null) || exit 0
if [[ -f "$SEEN_FILE" ]]; then
  CODE=$(printf '%s\n' "$CODE" | while IFS= read -r f; do
    grep -qxF "$BRANCH"$'\t'"$f" "$SEEN_FILE" || printf '%s\n' "$f"
  done)
fi
[[ -z "$CODE" ]] && exit 0
printf '%s\n' "$CODE" | awk -v b="$BRANCH" '{ print b "\t" $0 }' >> "$SEEN_FILE" 2>/dev/null || true

COUNT=$(printf '%s\n' "$CODE" | wc -l | tr -d ' ')
LIST=$(printf '%s\n' "$CODE" | head -n 10 | sed 's/^/- /')
[[ "$COUNT" -gt 10 ]] && LIST+=$'\n'"- … and $((COUNT - 10)) more"

REASON="TDD check (spec-with-code hook): Ruby code changed on this branch but nothing under spec/ did:
$LIST
This repo works Red -> Green -> Refactor. Before you stop, write or update the spec that covers this change (use the test-case-design skill for a new feature). If no spec is needed (for example a pure rename that existing specs already cover), say so to the user in one line and why. You won't be reminded about these files again on this branch."

jq -n --arg reason "$REASON" '{decision: "block", reason: $reason}'
exit 0
