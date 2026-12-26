#!/bin/bash
set -euo pipefail

INPUT=$(cat)
FILE=$(echo "$INPUT" | jq -r '.tool_input.file_path // empty')

deny() {
  jq -n --arg file "$1" --arg why "$2" '{
    hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: "deny",
      permissionDecisionReason: ("protect-files.sh: refusing to write/edit " + $file + " — " + $why)
    }
  }'
  exit 0
}

SECRETS="this path holds credentials or secrets."

[[ -z "$FILE" ]] && exit 0

check_path() {   # check_path <path>: denies (and exits) when it names a protected file
  case "$1" in
    */config/master.key|config/master.key) deny "$FILE" "$SECRETS" ;;
    */config/credentials.yml.enc|config/credentials.yml.enc) deny "$FILE" "$SECRETS" ;;
    */config/credentials/*|config/credentials/*) deny "$FILE" "$SECRETS" ;;
    */.env|.env) deny "$FILE" "$SECRETS" ;;
    */.env.*|.env.*) deny "$FILE" "$SECRETS" ;;
    *.pem) deny "$FILE" "$SECRETS" ;;
    */docs/private/data-guard-names.txt|docs/private/data-guard-names.txt)
      deny "$FILE" "hook 8's private name list. Nik writes it himself; Claude never creates, edits or reads it." ;;
    */.claude/hooks/data-guard-allow.txt|.claude/hooks/data-guard-allow.txt)
      deny "$FILE" "hook 8's exceptions. Only Nik adds a line: show him the output of .claude/hooks/data-guard.sh allow-entry <file> and why the value belongs in the repo." ;;
  esac
}

# The path as given, then resolved (docs//private/…, a/../…, ./…, a symlink), so another spelling
# of a protected path is refused too (Core Snags group 11).
check_path "$FILE"
# realpath -m doesn't need the path to exist, so it only fails on something like an unreadable cwd;
# the path as given has been checked above either way.
RESOLVED=$(realpath -m -- "$FILE" 2>/dev/null) || RESOLVED=""
[[ -n "$RESOLVED" && "$RESOLVED" != "$FILE" ]] && check_path "$RESOLVED"

# A migration that has already run is recorded in db/structure.sql's schema_migrations
# INSERT as ('<version>'). Editing it changes history that other databases (CI, PROD, a
# fresh checkout) will never replay. New, not-yet-run migrations stay editable.
if [[ "$FILE" =~ (^|/)db/[a-z_]*migrate/([0-9]{14})_[^/]+\.rb$ ]]; then
  VERSION="${BASH_REMATCH[2]}"
  STRUCTURE="${CLAUDE_PROJECT_DIR:-.}/db/structure.sql"
  if [[ -f "$STRUCTURE" ]] && grep -qF "('${VERSION}')" "$STRUCTURE"; then
    deny "$FILE" "migration ${VERSION} has already run (it is recorded in db/structure.sql). Write a new migration instead. If it only ever ran locally on this feature branch, roll it back first (bin/rails db:migrate:down VERSION=${VERSION}), then edit it and migrate again."
  fi
fi

exit 0
