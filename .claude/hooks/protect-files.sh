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

case "$FILE" in
  */config/master.key|config/master.key) deny "$FILE" "$SECRETS" ;;
  */config/credentials.yml.enc|config/credentials.yml.enc) deny "$FILE" "$SECRETS" ;;
  */config/credentials/*|config/credentials/*) deny "$FILE" "$SECRETS" ;;
  */.env|.env) deny "$FILE" "$SECRETS" ;;
  */.env.*|.env.*) deny "$FILE" "$SECRETS" ;;
  *.pem) deny "$FILE" "$SECRETS" ;;
esac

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
