#!/usr/bin/env bash
# .claude/skills/ship-block/scripts/ci_local.sh
#
# Runs what GitHub CI runs (.github/workflows/ci.yml + commit-lint.yml), in the
# same order and with the same commands, and prints one summary table.
# Run from the repo root (or a worktree root):
#
#   bash .claude/skills/ship-block/scripts/ci_local.sh             # everything, specs split like CI
#   bash .claude/skills/ship-block/scripts/ci_local.sh --quick     # no specs
#   bash .claude/skills/ship-block/scripts/ci_local.sh --coverage  # one full rspec run with COVERAGE=1
#   bash .claude/skills/ship-block/scripts/ci_local.sh --base origin/main
#
# Exit 0 only if every check that ran passed. Specs that can't reach the test
# database are reported NOT RUN (exit 0 for that row) so a sandbox without
# DB_PASSWORD doesn't look like a code failure; the summary says so loudly.

set -u
QUICK=0; COVERAGE=0; BASE="origin/main"
while [[ $# -gt 0 ]]; do
  case "$1" in
    --quick) QUICK=1 ;;
    --coverage) COVERAGE=1 ;;
    --base) BASE="$2"; shift ;;
    *) echo "unknown option $1"; exit 2 ;;
  esac
  shift
done

LOG_DIR="${TMPDIR:-/tmp}/ci_local.$$"; mkdir -p "$LOG_DIR"
ROWS=(); FAILED=0

row() { ROWS+=("$(printf '%-22s %-8s %s' "$1" "$2" "$3")"); }

run() { # name, logfile, command...
  local name="$1" log="$2"; shift 2
  echo "▶ $name: $*"
  "$@" >"$LOG_DIR/$log" 2>&1
  local code=$?
  tail -n 4 "$LOG_DIR/$log" | sed 's/^/    /'
  return $code
}

# ── commit-lint (commit-lint.yml) ─────────────────────────────────────────────
APPS=$(grep -m1 -oE 'APPS="[^"]+"' .githooks/commit-msg | cut -d'"' -f2)
TYPES="feat|fix|refactor|test|chore|docs|style|perf|build|revert"
REGEX="^(${APPS}):[[:space:]]+(${TYPES}):[[:space:]]+(.{10,})$"
BAD=""; STYLE=""
while IFS= read -r subject; do
  [[ -z "$subject" ]] && continue
  [[ "$subject" =~ $REGEX ]] || BAD+="      $subject"$'\n'
  [[ "$subject" =~ ^[A-Za-z_]+:(\ \ |$'\t') ]] && STYLE+="      $subject"$'\n'
done < <(git log "$BASE"..HEAD --pretty=format:%s 2>/dev/null | grep -v "^Merge ")
if [[ -n "$BAD" ]]; then row "commit-lint" "FAIL" "bad message(s), see above"; FAILED=1; echo "▶ commit-lint: invalid:"; printf '%s' "$BAD"
else row "commit-lint" "ok" "$(git rev-list --count "$BASE"..HEAD 2>/dev/null) commit(s) since $BASE"; fi
[[ -n "$STYLE" ]] && { echo "  note: tab/double space after the prefix (valid, but history uses one space):"; printf '%s' "$STYLE"; }

# ── scan_ruby ─────────────────────────────────────────────────────────────────
run "brakeman" brakeman.log bin/brakeman --no-pager -i config/brakeman.ignore
case $? in
  0) row "brakeman" "ok" "0 warnings" ;;
  5) row "brakeman" "FAIL(5)" "newer Brakeman released (--ensure-latest): bump the gem, not a finding"; FAILED=1 ;;
  3) row "brakeman" "FAIL(3)" "security warnings: fix them, don't add to brakeman.ignore"; FAILED=1 ;;
  *) row "brakeman" "FAIL" "see $LOG_DIR/brakeman.log"; FAILED=1 ;;
esac

if run "bundler-audit" audit.log bundle exec bundler-audit check --update; then row "bundler-audit" "ok" "no vulnerabilities"
else
  if grep -qiE "fail|could not|network|resolve" "$LOG_DIR/audit.log" && ! grep -q "^Name:" "$LOG_DIR/audit.log"; then
    row "bundler-audit" "NOT RUN" "couldn't update the advisory DB (network?)"; FAILED=1
  else
    row "bundler-audit" "FAIL" "$(grep -c '^Name:' "$LOG_DIR/audit.log") advisory(ies): $(grep '^Name:' "$LOG_DIR/audit.log" | awk '{print $2}' | sort -u | paste -sd, -)"; FAILED=1
  fi
fi

# ── scan_js ───────────────────────────────────────────────────────────────────
if run "importmap-audit" importmap.log bin/importmap-audit; then row "importmap-audit" "ok" "clean"
else row "importmap-audit" "FAIL" "see $LOG_DIR/importmap.log"; FAILED=1; fi

# ── data_guard ────────────────────────────────────────────────────────────────
# GitHub CI has no private name list, so it checks emails and phone numbers only; here the name list
# is used too when it exists (it's git-ignored and Nik's).
if run "data-guard" data_guard.log .claude/hooks/data-guard.sh scan; then row "data-guard" "ok" "no personal data found"
else row "data-guard" "FAIL" "see $LOG_DIR/data_guard.log"; FAILED=1; fi

# ── lint ──────────────────────────────────────────────────────────────────────
if run "rubocop" rubocop.log bin/rubocop; then row "rubocop" "ok" "$(grep -oE '[0-9]+ files inspected' "$LOG_DIR/rubocop.log")"
else row "rubocop" "FAIL" "$(tail -n1 "$LOG_DIR/rubocop.log")"; FAILED=1; fi

# ── test / system tests ───────────────────────────────────────────────────────
spec_summary() { grep -E "[0-9]+ examples?, [0-9]+ failures?" "$LOG_DIR/$1" | tail -n1; }

if [[ $QUICK -eq 1 ]]; then
  row "rspec" "skipped" "--quick"
elif ! RAILS_ENV=test bin/rails runner 'ActiveRecord::Base.connection.execute("select 1")' >"$LOG_DIR/db.log" 2>&1; then
  reason=$(grep -m1 -oE "fe_sendauth[^\"]*|password authentication failed[^\"]*|could not connect[^\"]*|does not exist" "$LOG_DIR/db.log")
  row "rspec" "NOT RUN" "test DB unreachable (${reason:-see $LOG_DIR/db.log}); user must run the specs"
  DB_MISSING=1
elif [[ $COVERAGE -eq 1 ]]; then
  if run "rspec (COVERAGE=1)" rspec.log env COVERAGE=1 bundle exec rspec; then row "rspec+coverage" "ok" "$(spec_summary rspec.log); $(grep -oE 'Line coverage: [^)]*\)' "$LOG_DIR/rspec.log")"
  else row "rspec+coverage" "FAIL" "$(spec_summary rspec.log) $(grep -oE 'Line coverage: [^)]*\)' "$LOG_DIR/rspec.log")"; FAILED=1; fi
else
  if run "rspec (non-feature)" rspec_unit.log bundle exec rspec spec/ --exclude-pattern "spec/features/**/*_spec.rb"; then row "rspec non-feature" "ok" "$(spec_summary rspec_unit.log)"
  else row "rspec non-feature" "FAIL" "$(spec_summary rspec_unit.log)"; FAILED=1; fi
  if run "rspec (system)" rspec_features.log bundle exec rspec spec/features/; then row "rspec system" "ok" "$(spec_summary rspec_features.log)"
  else row "rspec system" "FAIL" "$(spec_summary rspec_features.log)"; FAILED=1; fi
fi

echo
echo "════ CI-local summary ($(git branch --show-current) vs $BASE) ════"
printf '%s\n' "${ROWS[@]}"
echo "logs: $LOG_DIR"
[[ ${DB_MISSING:-0} -eq 1 ]] && echo "!! Specs were NOT run. Don't report them as passing; give the user the command."
exit $FAILED
