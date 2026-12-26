#!/bin/bash
# .claude/hooks/tests/protect-files.test.sh
#
# Offline tests for the two guards on hook 8's own files (Snag #142): the private name list
# (docs/private/data-guard-names.txt, Nik's) and the exceptions (.claude/hooks/data-guard-allow.txt).
#   - .claude/hooks/protect-files.sh, the PreToolUse hook on Edit/Write: hook JSON on stdin.
#   - the hookify rule .claude/hookify.block-protected-files-shell-write.local.md, for shell writes:
#     its pattern, compiled the way hookify does (Python re.search, case-insensitive).
# Nothing here writes either file; the commands below are only matched against the pattern.
#
#   bash .claude/hooks/tests/protect-files.test.sh

set -u
HOOKS="${HOOKS:-$(cd "$(dirname "$0")/.." && pwd)}"
ROOT=$(cd "$HOOKS/../.." && pwd)
PASS=0; FAIL=0
NAMES="docs/private/data-guard-names.txt"
ALLOW=".claude/hooks/data-guard-allow.txt"

hook() {   # hook <tool> <file_path>: prints deny, allow (exit 0, no output) or error (anything else)
  local out code
  out=$(jq -n --arg t "$1" --arg f "$2" '{tool_name:$t, tool_input:{file_path:$f, content:"x"}}' | "$HOOKS/protect-files.sh"); code=$?
  if [[ "$out" == *'"permissionDecision": "deny"'* ]]; then echo deny
  elif (( code == 0 )) && [[ -z "$out" ]]; then echo allow
  else echo "error (exit $code)"; fi
}
expect() { # expect <name> <want> <got>
  if [[ "$2" == "$3" ]]; then PASS=$((PASS + 1)); echo "PASS  $1"
  else FAIL=$((FAIL + 1)); echo "FAIL  $1 (expected $2, got $3)"; fi
}

# 1) Happy Path: the hook refuses Edit and Write to both files, repo-relative or absolute
for tool in Edit Write; do
  expect "$tool of the name list, relative, denied" deny "$(hook "$tool" "$NAMES")"
  expect "$tool of the name list, absolute, denied" deny "$(hook "$tool" "$ROOT/$NAMES")"
  expect "$tool of the allow file, relative, denied" deny "$(hook "$tool" "$ALLOW")"
  expect "$tool of the allow file, absolute, denied" deny "$(hook "$tool" "$ROOT/$ALLOW")"
done
reason=$(jq -n --arg f "$NAMES" '{tool_name:"Write", tool_input:{file_path:$f}}' | "$HOOKS/protect-files.sh")
expect "the name list's refusal says Nik writes it" yes "$([[ "$reason" == *"Nik writes it himself"* ]] && echo yes || echo no)"

# 2) Negative Path: other files near them are let through
expect "another file in docs/private allowed" allow "$(hook Write "docs/private/notes.md")"
expect "data-guard.sh itself allowed" allow "$(hook Edit ".claude/hooks/data-guard.sh")"
expect "a file named like the allow file elsewhere allowed" allow "$(hook Write "spec/fixtures/data-guard-allow.txt.example")"
expect "a file named like the list elsewhere allowed" allow "$(hook Write "docs/data-guard-names.md")"

# 3) Alternative Paths: another spelling of the same path is refused too (the hook resolves it)
expect "the name list as docs//private/… denied" deny "$(hook Write "docs//private/data-guard-names.txt")"
expect "the name list through private/../private denied" deny "$(hook Write "docs/private/../private/data-guard-names.txt")"
expect "the allow file through ./ and hooks/../hooks denied" deny "$(hook Edit "./.claude/hooks/../hooks/data-guard-allow.txt")"
expect "a secret through a/../ denied" deny "$(hook Write "config/../config/master.key")"

# 4) Edge Cases: the hookify rule (shell writes blocked; reading the allow file and allow-entry let
# through). The rule is only about writes: reading the name list is refused by Nik's rule, not here.
rule_out=$(python3 - "$ROOT/.claude/hookify.block-protected-files-shell-write.local.md" <<'PY'
import re, sys
rule = open(sys.argv[1]).read().splitlines()
pattern = next(line[len("pattern: "):] for line in rule if line.startswith("pattern: "))
rx = re.compile(pattern.strip('"').strip("'"), re.IGNORECASE)
names, allow = "docs/private/data-guard-names.txt", ".claude/hooks/data-guard-allow.txt"
block = []
for f in (names, allow):
    block += [f"echo x > {f}", f"echo x >> {f}", f"printf 'x' | tee {f}", f"printf 'x' | tee -a {f}",
              f"sed -i 's/a/b/' {f}", f"cp /tmp/list {f}", f"mv /tmp/list {f}", f"rm {f}",
              f"echo x > ./{f}", f'echo x > "/home/someone/repo/{f}"', f"truncate -s 0 {f}",
              f"install -m 644 /tmp/list {f}", f"ln -sf /tmp/list {f}", f"perl -pi -e 's/a/b/' {f}"]
passes = [f"cat {allow}", f"grep -c x {allow}", f"wc -l {allow}", f"git check-ignore {names}"]
passes += [".claude/hooks/data-guard.sh allow-entry spec/a_spec.rb", "echo x > docs/private/notes.md",
           "echo x > .claude/hooks/data-guard.sh.bak"]
ok = bad = 0
for cmd in block:
    if rx.search(cmd): ok += 1; print(f"PASS  rule blocks: {cmd}")
    else: bad += 1; print(f"FAIL  rule should block: {cmd}")
for cmd in passes:
    if not rx.search(cmd): ok += 1; print(f"PASS  rule lets through: {cmd}")
    else: bad += 1; print(f"FAIL  rule should let through: {cmd}")
print(f"RULE {ok} {bad}")
PY
) || { FAIL=$((FAIL + 1)); echo "FAIL  the rule's pattern couldn't be read or compiled"; }
printf '%s\n' "$rule_out" | grep -v '^RULE '
read -r _ ok bad <<< "$(printf '%s\n' "$rule_out" | grep '^RULE ')"
PASS=$((PASS + ${ok:-0})); FAIL=$((FAIL + ${bad:-0}))

echo; echo "$PASS passed, $FAIL failed"
[[ $FAIL -eq 0 ]]
