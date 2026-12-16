#!/usr/bin/env bash
# .claude/skills/rails-conventions/scripts/test_check_refs.sh
#
# Smoke test for check_refs.sh: the real skill passes (exit 0), a copy with planted stale
# references fails with one MISSING line each (exit 1), and a run that can't check anything
# (outside the repo, or a skill folder without SKILL.md) is an error (exit 2), never OK.
set -u
DIR=$(cd "$(dirname "$0")" && pwd)
CHECK="$DIR/check_refs.sh"
SKILL=$(dirname "$DIR")
fails=0
tmp=$(mktemp -d)
trap 'rm -r "$tmp"' EXIT

expect() {   # expect <name> <exit code> <output pattern> -- <command...>
  local name=$1 want=$2 pattern=$3; shift 4
  local out code
  out=$("$@" 2>&1); code=$?
  if [ "$code" -eq "$want" ] && grep -qE "$pattern" <<< "$out"; then
    echo "PASS $name"
  else
    echo "FAIL $name (exit $code, wanted $want and /$pattern/):"; sed 's/^/    /' <<< "$out"
    fails=$((fails + 1))
  fi
}

cd "$SKILL" || exit 2
expect "real skill passes" 0 '^OK: [1-9][0-9]* paths, [1-9][0-9]* names, [0-9]+ skipped$' -- env -u RC_SKILL_DIR bash "$CHECK"

mkdir -p "$tmp/stale"
cp -r "$SKILL/SKILL.md" "$SKILL/references" "$tmp/stale/"
echo 'Stale: `app/models/nope.rb`, `Dossier::Nope`, `Policy#nope?`, `Recipe::NOPE_X`, `NOPE_TOP_LEVEL`, `Policy#can_read`, `Policy#full_name`, `Person.nope`, `Nope::`.' >> "$tmp/stale/SKILL.md"
expect "planted stale references fail" 1 '^9 stale reference' -- env RC_SKILL_DIR="$tmp/stale" bash "$CHECK"
expect "a missing path is named" 1 'MISSING PATH: app/models/nope.rb' -- env RC_SKILL_DIR="$tmp/stale" bash "$CHECK"
expect "a bare UPPER_SNAKE constant is checked" 1 'MISSING NAME: NOPE_TOP_LEVEL' -- env RC_SKILL_DIR="$tmp/stale" bash "$CHECK"
expect "a method on another class doesn't count (Person#full_name)" 1 'MISSING METHOD: Policy#full_name$' -- env RC_SKILL_DIR="$tmp/stale" bash "$CHECK"
expect "a class method is checked" 1 'MISSING METHOD: Person.nope$' -- env RC_SKILL_DIR="$tmp/stale" bash "$CHECK"
expect "a namespace is checked" 1 'MISSING NAME: Nope$' -- env RC_SKILL_DIR="$tmp/stale" bash "$CHECK"
expect "a method prefix doesn't count (can_read vs can_read?)" 1 'MISSING METHOD: Policy#can_read$' -- env RC_SKILL_DIR="$tmp/stale" bash "$CHECK"

mkdir -p "$tmp/empty"
expect "no SKILL.md is an error" 2 '^ERROR: .*SKILL.md not found' -- env RC_SKILL_DIR="$tmp/empty" bash "$CHECK"

mkdir -p "$tmp/unreadable/references"
echo "Has a \`app/models/policy.rb\` reference." > "$tmp/unreadable/SKILL.md"
expect "a references folder without .md files is an error" 2 "^ERROR: can't read the skill docs" -- env RC_SKILL_DIR="$tmp/unreadable" bash "$CHECK"

mkdir -p "$tmp/norefs/references"
echo "No references here." > "$tmp/norefs/SKILL.md"
echo "None here either." > "$tmp/norefs/references/models.md"
expect "no references is an error" 2 '^ERROR: no references' -- env RC_SKILL_DIR="$tmp/norefs" bash "$CHECK"

expect "outside a git repo is an error" 2 '^ERROR: not inside a git repository' -- bash -c "cd '$tmp' && bash '$CHECK'"

[ "$fails" -eq 0 ] && echo "ALL PASS" || { echo "$fails FAILED"; exit 1; }
