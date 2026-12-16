#!/bin/bash
# .claude/hooks/tests/spec-with-code.test.sh
#
# Offline tests for the spec-with-code Stop hook (hook 5). Each case builds a throwaway git repo
# with an origin/main, changes files, feeds the hook a Stop event on stdin and checks whether it
# blocks (prints {"decision":"block"}) or allows (prints nothing).
#
#   bash .claude/hooks/tests/spec-with-code.test.sh

set -u
HOOK="${HOOK:-$(cd "$(dirname "$0")/.." && pwd)/spec-with-code.sh}"   # HOOK=<path> tests another copy
WORK=$(mktemp -d)
trap 'rm -rf "${WORK:?}"' EXIT
PASS=0; FAIL=0

new_repo() {   # a repo whose main is pushed to a bare origin, on a feature branch
  local dir="$WORK/$1"
  git init -q --bare "$dir.origin.git"
  git init -q -b main "$dir"
  (
    cd "$dir" || exit 1
    git config user.email t@example.com; git config user.name T
    mkdir -p app/models lib spec/models
    echo "class A; end" > app/models/a.rb
    git add . && git commit -q -m init
    git remote add origin "$dir.origin.git" && git push -q origin main
    git switch -q -c feature/x
  )
  printf '%s' "$dir"
}

run_hook() {   # run_hook <dir> [stop_hook_active] -> the hook's stdout
  printf '{"cwd":"%s","stop_hook_active":%s}' "$1" "${2:-false}" | "$HOOK"
}

check() {      # check <name> <expect block|allow> <output> [text the reason must contain] [text it must not]
  local name=$1 expect=$2 out=$3 must=${4:-} mustnot=${5:-} got=allow
  [[ "$out" == *'"decision": "block"'* || "$out" == *'"decision":"block"'* ]] && got=block
  if [[ "$got" == "$expect" ]] && { [[ -z "$must" ]] || [[ "$out" == *"$must"* ]]; } \
     && { [[ -z "$mustnot" ]] || [[ "$out" != *"$mustnot"* ]]; }; then
    PASS=$((PASS + 1)); echo "PASS  $name"
  else
    FAIL=$((FAIL + 1)); echo "FAIL  $name (expected $expect, got $got)"; echo "$out" | sed 's/^/      /'
  fi
}

# 1. Nothing changed -> allow
d=$(new_repo t1); check "nothing changed" allow "$(run_hook "$d")"

# 2. Code changed, no spec -> block, naming the file
d=$(new_repo t2); echo "class A; def x; end; end" > "$d/app/models/a.rb"
check "code without spec blocks" block "$(run_hook "$d")" "app/models/a.rb"

# 3. Claude was sent back already (stop_hook_active) -> allow
check "stop_hook_active allows" allow "$(run_hook "$d" true)"

# 4. A later turn on the same branch, same file -> allow (the bug fixed on 2026-12-16)
check "same file, later turn: not again" allow "$(run_hook "$d")"

# 5. A new code file on the same branch -> block, naming only the new one
echo "class B; end" > "$d/app/models/b.rb"
check "new file still caught, old one not repeated" block "$(run_hook "$d")" "app/models/b.rb" "app/models/a.rb"

# 6. Same file on another branch -> block again
d=$(new_repo t6); echo "class A; def x; end; end" > "$d/app/models/a.rb"; run_hook "$d" >/dev/null
git -C "$d" switch -q -c feature/y
check "another branch reminds again" block "$(run_hook "$d")" "app/models/a.rb"

# 7. Code and spec changed -> allow
d=$(new_repo t7); echo "class A; def x; end; end" > "$d/app/models/a.rb"; echo "# spec" > "$d/spec/models/a_spec.rb"
check "code with spec allows" allow "$(run_hook "$d")"

# 8. Committed code change, no spec -> block
d=$(new_repo t8); echo "class A; def x; end; end" > "$d/app/models/a.rb"; git -C "$d" commit -qam change
check "committed change blocks" block "$(run_hook "$d")" "app/models/a.rb"

# 9. Only a deletion -> allow
d=$(new_repo t9); git -C "$d" rm -q app/models/a.rb
check "deletion only allows" allow "$(run_hook "$d")"

# 10. Only non-Ruby files (a view) -> allow
d=$(new_repo t10); mkdir -p "$d/app/views"; echo "<p>" > "$d/app/views/x.html.erb"
check "view only allows" allow "$(run_hook "$d")"

# 11. New untracked lib file -> block
d=$(new_repo t11); echo "module L; end" > "$d/lib/l.rb"
check "untracked lib file blocks" block "$(run_hook "$d")" "lib/l.rb"

# 12. More than 10 files -> list capped
d=$(new_repo t12); for i in $(seq 1 12); do echo "class C$i; end" > "$d/app/models/c$i.rb"; done
check "10-file cap" block "$(run_hook "$d")" "… and 2 more"

# 13. cwd in a subdirectory -> still finds the repo
d=$(new_repo t13); echo "class A; def x; end; end" > "$d/app/models/a.rb"
check "cwd in subdirectory" block "$(run_hook "$d/app/models")" "app/models/a.rb"

# 14. Not a git repo -> allow
mkdir -p "$WORK/plain"; check "not a git repo allows" allow "$(run_hook "$WORK/plain")"

# 15. Garbage on stdin -> allow
check "garbage stdin allows" allow "$(printf 'not json' | "$HOOK")"

echo; echo "$PASS passed, $FAIL failed"
[[ $FAIL -eq 0 ]]
