#!/usr/bin/env bash
# .claude/skills/rails-conventions/scripts/check_refs.sh
#
# Checks that every file path and class/module/constant the rails-conventions skill names in
# backticks still exists in the repo. Run from anywhere in the repo.
#   exit 0: "OK: <n> paths, <m> names, <k> skipped" (skipped = capitalised spans that aren't a
#           checkable reference, e.g. a label; -v lists them)
#   exit 1: one MISSING line per stale reference
#   exit 2: nothing could be checked (not in a git repo, skill docs missing or unreadable, or no
#           references found), so a green result is never a check that checked nothing.
# RC_SKILL_DIR points it at another copy of the skill (used by test_check_refs.sh).
set -u
verbose=0; [ "${1:-}" = "-v" ] && verbose=1
ROOT=$(git rev-parse --show-toplevel) || { echo "ERROR: not inside a git repository"; exit 2; }
SKILL="${RC_SKILL_DIR:-$ROOT/.claude/skills/rails-conventions}"
cd "$ROOT" || { echo "ERROR: can't cd to $ROOT"; exit 2; }
[ -f "$SKILL/SKILL.md" ] || { echo "ERROR: $SKILL/SKILL.md not found"; exit 2; }

docs=("$SKILL/SKILL.md" "$SKILL"/references/*.md)
missing=0 paths=0 names=0 skipped=0

# Every `code span` in the docs, one per line.
spans=$(grep -ohE '`[^`]+`' "${docs[@]}")
[ $? -ge 2 ] && { echo "ERROR: can't read the skill docs in $SKILL"; exit 2; }   # 1 = no matches, checked below
spans=$(printf '%s\n' "$spans" | tr -d '`' | sort -u)

search_dirs=(app config)
[ -d lib ] && search_dirs+=(lib)

while IFS= read -r span; do
  [ -z "$span" ] && continue
  case "$span" in *"<"*|*"*"*|*" "*) continue ;; esac   # placeholders, globs, code

  # A repo path: starts with a known top-level folder.
  if [[ "$span" =~ ^(app|config|db|spec|lib|docs|\.claude)/ ]]; then
    paths=$((paths + 1))
    if [ ! -e "$span" ]; then
      echo "MISSING PATH: $span"; missing=$((missing + 1))
    fi
    continue
  fi

  # A constant: Foo, FOO_BAR, Foo::Bar, a namespace Foo::, or a method: Foo#bar, Foo#bar=,
  # Foo#bar?, Foo.bar (class method).
  if [[ "$span" =~ ^([A-Z][A-Za-z0-9_]*(::[A-Z][A-Za-z0-9_]*)*)(::)?(([#.])([a-z_][a-z0-9_]*[?!=]?))?$ ]]; then
    const="${BASH_REMATCH[1]}" kind="${BASH_REMATCH[5]}" method="${BASH_REMATCH[6]}"
    last="${const##*::}"
    # Skip Ruby/Rails names that aren't the app's own.
    case "$const" in
      ActiveSupport*|ActiveRecord*|ApplicationRecord|Date|Time|Turbo*|LucideRails*|FriendlyId*) continue ;;
      Back) continue ;;   # a button label, not a constant
    esac
    names=$((names + 1))
    if [[ "$last" =~ ^[A-Z][A-Z0-9_]+$ ]]; then
      pattern="^\s*${last}\s*="                       # a constant like DELETION_RETENTION_PERIOD
    else
      pattern="^\s*((class|module)\s+([A-Za-z0-9]+::)*${last}\b|${last}\s*=)"   # incl. Level = Struct.new
    fi
    files=$(grep -rlE "$pattern" "${search_dirs[@]}")
    if [ -z "$files" ]; then
      echo "MISSING NAME: $const"; missing=$((missing + 1)); continue
    fi
    if [ -n "$method" ]; then
      # The whole method name, in a file that defines the constant: `def name`, `def name(`,
      # `def name =`; a class method (Foo.bar) as `def self.name`.
      method_re=${method//\?/\\?}
      prefix='def (self\.)?'; [ "$kind" = "." ] && prefix='def self\.'
      # shellcheck disable=SC2086 # $files is one path per line, none with spaces
      if ! grep -qE "${prefix}${method_re}([( ]|$)" $files; then
        echo "MISSING METHOD: $span"; missing=$((missing + 1))
      fi
    fi
  elif [[ "$span" =~ ^[A-Z] ]]; then
    skipped=$((skipped + 1)); [ "$verbose" -eq 1 ] && echo "SKIPPED: $span"
  fi
done <<< "$spans"

if [ $((paths + names)) -eq 0 ]; then
  echo "ERROR: no references found in $SKILL: docs empty or unreadable?"
  exit 2
fi
if [ "$missing" -gt 0 ]; then
  echo "$missing stale reference(s) in .claude/skills/rails-conventions/"
  exit 1
fi
echo "OK: $paths paths, $names names, $skipped skipped"
