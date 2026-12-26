#!/bin/bash
# .claude/hooks/session-context.sh
#
# SessionStart hook (hook 6). When a session starts, resumes, is cleared or compacted, prints a
# short "where are we" block that Claude Code adds to Claude's context (plain stdout on exit 0):
#   - the branch (or the detached commit)
#   - `git status --short`, first 20 lines, then a count of the rest
#   - the last 3 commit subjects
#   - docs/context-prompts/active/intent.md, first 60 lines, then a count of the rest
#     (one line saying so if the file is missing)
#   - one line when docs/private/data-guard-names.txt (hook 8's private name list) is missing here
#     and in the main checkout, saying names aren't being checked. The list itself is never read.
#   - one line when core.hooksPath isn't .githooks, so the pre-commit data check isn't running
#   - one line when grep has no -P (PCRE), so hook 8 can't check phone numbers on writes and the
#     commit check stops every commit
#
# The working directory comes from the input's `cwd` (a worktree or a subdirectory), else
# $CLAUDE_PROJECT_DIR; paths are then taken from the repo root.
# Output is built in full first and printed once, capped at 9,000 characters (Claude Code moves
# hook output over 10,000 characters to a file and shows only a preview).
# Fails open: unreadable or non-JSON input, missing jq, not a git repo, or any other error
# -> prints nothing and exits 0.

set -u
trap 'exit 0' ERR

STATUS_LINES=20
COMMITS=3
INTENT_LINES=60
MAX_CHARS=9000
INTENT_PATH="docs/context-prompts/active/intent.md"

INPUT=$(cat) || exit 0
command -v jq >/dev/null 2>&1 || exit 0
printf '%s' "$INPUT" | jq -e 'type == "object"' >/dev/null 2>&1 || exit 0

DIR=$(printf '%s' "$INPUT" | jq -r '.cwd // empty' 2>/dev/null) || exit 0
[[ -n "$DIR" ]] || DIR="${CLAUDE_PROJECT_DIR:-}"
[[ -n "$DIR" ]] || exit 0
cd "$DIR" 2>/dev/null || exit 0
TOP=$(git rev-parse --show-toplevel 2>/dev/null) || exit 0
cd "$TOP" || exit 0

BRANCH=$(git branch --show-current 2>/dev/null) || exit 0
if [[ -z "$BRANCH" ]]; then
  SHA=$(git rev-parse --short HEAD 2>/dev/null || true)
  BRANCH="(detached at ${SHA:-no commits})"
fi

STATUS=$(git status --short 2>/dev/null) || exit 0
if [[ -z "$STATUS" ]]; then
  STATUS_TEXT="(clean)"
else
  STATUS_COUNT=$(printf '%s\n' "$STATUS" | wc -l | tr -d ' ')
  STATUS_TEXT=$(printf '%s\n' "$STATUS" | head -n "$STATUS_LINES")
  if [[ "$STATUS_COUNT" -gt "$STATUS_LINES" ]]; then
    STATUS_TEXT+=$'\n'"… and $((STATUS_COUNT - STATUS_LINES)) more ($STATUS_COUNT changed paths in all)"
  fi
fi

LOG=$(git log -n "$COMMITS" --format='%h %s' 2>/dev/null || true)
[[ -n "$LOG" ]] || LOG="(no commits yet)"

if [[ -f "$INTENT_PATH" && -r "$INTENT_PATH" ]]; then
  INTENT_COUNT=$(wc -l < "$INTENT_PATH" | tr -d ' ')
  INTENT_TEXT=$(head -n "$INTENT_LINES" "$INTENT_PATH")
  if [[ "$INTENT_COUNT" -gt "$INTENT_LINES" ]]; then
    INTENT_TEXT+=$'\n'"… ($((INTENT_COUNT - INTENT_LINES)) more lines in $INTENT_PATH)"
  fi
  INTENT_BLOCK="## Current intent ($INTENT_PATH)"$'\n'"$INTENT_TEXT"
else
  INTENT_BLOCK="No $INTENT_PATH yet: ask what we are working on, or write one from docs/context-prompts/templates/Intent_-_TEMPLATE.md."
fi

NAMES_REL="docs/private/data-guard-names.txt"
NAMES_NOTE=""
if [[ ! -r "$NAMES_REL" ]]; then
  COMMON=$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null || true)
  if [[ -z "$COMMON" || ! -r "$(dirname "$COMMON")/$NAMES_REL" ]]; then
    NAMES_NOTE=$'\n\n'"Data guard (hook 8): no $NAMES_REL, so names aren't being checked (emails and phone numbers still are). Nik writes that file; Claude never creates or reads it."
  fi
fi

if ! printf 'x\n' | grep -q -P 'x' 2>/dev/null; then
  NAMES_NOTE+=$'\n\n'"Data guard (hook 8): grep has no -P (PCRE), so phone numbers aren't checked on writes (emails and names still are), and the pre-commit check and scan stop. Install a grep with PCRE (GNU grep built with libpcre2)."
fi

HOOKS_PATH=$(git config core.hooksPath 2>/dev/null || true); HOOKS_PATH="${HOOKS_PATH%/}"
MAIN_TOP=$(dirname "$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null || echo .)")
if [[ "$HOOKS_PATH" != .githooks && "$HOOKS_PATH" != "$TOP/.githooks" && "$HOOKS_PATH" != "$MAIN_TOP/.githooks" ]]; then
  NAMES_NOTE+=$'\n\n'"Git hooks (hook 8): core.hooksPath is not .githooks, so the pre-commit data check and the commit-message check don't run. Nik fixes it with: git config core.hooksPath .githooks"
fi

OUT="# Session context (from .claude/hooks/session-context.sh)

Branch: $BRANCH

## git status --short
$STATUS_TEXT

## Last $COMMITS commits
$LOG

$INTENT_BLOCK$NAMES_NOTE"

if [[ ${#OUT} -gt $MAX_CHARS ]]; then
  OUT="${OUT:0:$MAX_CHARS}"$'\n'"… (session context cut at $MAX_CHARS characters)"
fi

printf '%s\n' "$OUT"
exit 0
