#!/usr/bin/env bash
# .claude/skills/rails-conventions/scripts/check_refs.sh
#
# Checks that every file path and class/module/constant the rails-conventions skill names in
# backticks still exists in the repo. Prints one line per stale name and exits 1 if any;
# prints "OK: <n> paths, <m> names" and exits 0 otherwise. Run from anywhere in the repo.
set -u
ROOT=$(git rev-parse --show-toplevel)
SKILL="$ROOT/.claude/skills/rails-conventions"
cd "$ROOT" || exit 2

docs=("$SKILL/SKILL.md" "$SKILL"/references/*.md)
missing=0 paths=0 names=0

# Every `code span` in the docs, one per line.
spans=$(grep -ohE '`[^`]+`' "${docs[@]}" | tr -d '`' | sort -u)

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

  # A constant: Foo, Foo::Bar, Foo::BAR_BAZ, or Foo#method / Foo::Bar#method.
  if [[ "$span" =~ ^([A-Z][A-Za-z0-9]*(::[A-Z][A-Za-z0-9_]*)*)(#([a-z_?!]+))?$ ]]; then
    const="${BASH_REMATCH[1]}" method="${BASH_REMATCH[4]}"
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
    if ! grep -rqE "$pattern" app lib config 2>/dev/null; then
      echo "MISSING NAME: $const"; missing=$((missing + 1)); continue
    fi
    if [ -n "$method" ] && ! grep -rqF "def ${method}" app lib 2>/dev/null; then
      echo "MISSING METHOD: $span"; missing=$((missing + 1))
    fi
  fi
done <<< "$spans"

if [ "$missing" -gt 0 ]; then
  echo "$missing stale reference(s) in .claude/skills/rails-conventions/"
  exit 1
fi
echo "OK: $paths paths, $names names"
