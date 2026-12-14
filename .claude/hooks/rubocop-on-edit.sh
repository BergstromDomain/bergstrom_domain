#!/bin/bash
# .claude/hooks/rubocop-on-edit.sh
#
# PostToolUse hook for Edit|Write|MultiEdit. Runs RuboCop's *safe* autocorrect (-a, never -A)
# on the Ruby file Claude just changed, then tells Claude what happened via additionalContext:
#   - which offences were fixed (so Claude re-reads the file before its next Edit), and
#   - which offences are left for Claude to fix by hand.
# Silent when the file is clean. Never blocks: the edit has already happened.
#
# Why not the old inline `bin/rubocop ...; true`: it always exited 0, so its output only
# reached the transcript view, never Claude; and its relative bin/rubocop failed whenever
# the shell was not at the repo root.

set -uo pipefail

FILE=$(jq -r '.tool_input.file_path // empty')
ROOT="${CLAUDE_PROJECT_DIR:-$(pwd)}"

[[ -z "$FILE" ]] && exit 0
case "$FILE" in
  *.rb|*.rake|*/Gemfile|*.gemspec) ;;
  *) exit 0 ;;
esac
case "$FILE" in
  "$ROOT"/*) ;;      # only files inside this repo, so the repo's .rubocop.yml applies
  *) exit 0 ;;
esac
[[ -f "$FILE" ]] || exit 0
cd "$ROOT" || exit 0

# --force-exclusion: respect .rubocop.yml's Exclude list even for an explicitly named file.
OUT=$(bin/rubocop -a --force-exclusion --format emacs "$FILE" 2>&1)
CODE=$?

REL="${FILE#"$ROOT"/}"
CORRECTED=$(printf '%s\n' "$OUT" | grep -F "[Corrected]" | sed "s|^$ROOT/||")
LEFT=$(printf '%s\n' "$OUT" | grep -E "^$ROOT/.+:[0-9]+:[0-9]+: [A-Z]: " | grep -vF "[Corrected]" | sed "s|^$ROOT/||")

MSG=""
if [[ $CODE -ge 2 ]]; then
  MSG="RuboCop could not check $REL (exit $CODE): $(printf '%s' "$OUT" | tail -n 3)"
else
  if [[ -n "$CORRECTED" ]]; then
    MSG+="RuboCop safe-autocorrected $REL after your edit, so the file on disk changed. Re-read it before editing it again. Fixed:"$'\n'"$CORRECTED"$'\n'
  fi
  if [[ -n "$LEFT" ]]; then
    MSG+="RuboCop offences left in $REL that autocorrect can't fix. Fix them now; CI runs the same check:"$'\n'"$LEFT"
  fi
fi

[[ -z "$MSG" ]] && exit 0

jq -n --arg ctx "$MSG" '{
  hookSpecificOutput: {
    hookEventName: "PostToolUse",
    additionalContext: $ctx
  }
}'
exit 0
