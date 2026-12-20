#!/bin/bash
# .claude/hooks/tests/data-guard.test.sh
#
# Offline tests for hook 8, the data guard (.claude/hooks/data-guard.sh), in each of its places:
# the write hook (PreToolUse on Edit/Write/MultiEdit/NotebookEdit), the prompt hook
# (UserPromptSubmit), the git pre-commit check, the whole-repo scan, and the line
# session-context.sh prints when the private name list is missing.
#
# Every case runs in a throwaway git repo with its own made-up name list. All data is made up.
# The values the scanner must flag are built from parts at run time (mail, phone below), so
# this file never holds one and passes the scanner itself (case 40).
#
#   bash .claude/hooks/tests/data-guard.test.sh

set -u
HOOKS="${HOOKS:-$(cd "$(dirname "$0")/.." && pwd)}"   # HOOKS=<dir> tests another copy
GUARD="$HOOKS/data-guard.sh"
REPO_ROOT=$(cd "$HOOKS/../.." && pwd)
WORK=$(mktemp -d)
trap 'rm -rf "${WORK:?}"' EXIT
PASS=0; FAIL=0

# ── Made-up values, built from parts ────────────────────────────────────────────────────────
AT='@'
mail()  { printf '%s%s%s' "$1" "$AT" "$2"; }   # mail jane.citizen inbox.net.au
phone() { local IFS=''; printf '%s' "$*"; }    # phone 04 "12 3" "45 678"

REAL_MAIL=$(mail quinn.made-up inboxmail.com.au)
REAL_MAIL2=$(mail rowan.fictional workplace.se)
AU_MOBILE=$(phone 04 "12 3" "45 678")
AU_MOBILE_INTL=$(phone "+61 4" "12 3" "45 679")
AU_LANDLINE=$(phone "(07) 3" "123 4" "567")
SE_MOBILE=$(phone 07 "0-123 4" "5 67")
SE_MOBILE_INTL=$(phone "+46 7" "0 123 4" "5 68")
SE_LANDLINE=$(phone 08 "-123 4" "56 78")

# ── Helpers ─────────────────────────────────────────────────────────────────────────────────
new_repo() {   # a repo with a git-ignored docs/private/ holding a made-up name list
  local dir="$WORK/$1"
  git init -q -b main "$dir"
  (
    cd "$dir" || exit 1
    git config user.email t@example.com; git config user.name T; git config core.hooksPath /dev/null
    mkdir -p docs/private spec .claude/hooks
    printf '/docs/private/\n/tmp/\n' > .gitignore
    printf '# made-up names\nZorblatt Industries\nQuexford\n\n=ZQX\n' > docs/private/data-guard-names.txt
    echo "# spec" > spec/a_spec.rb
    git add . && git commit -q -m init
  )
  printf '%s' "$dir"
}

write_json() {   # write_json <file_path> <content>
  jq -n --arg f "$1" --arg c "$2" '{hook_event_name:"PreToolUse", tool_name:"Write", tool_input:{file_path:$f, content:$c}}'
}
edit_json() {    # edit_json <file_path> <old> <new>
  jq -n --arg f "$1" --arg o "$2" --arg n "$3" \
    '{hook_event_name:"PreToolUse", tool_name:"Edit", tool_input:{file_path:$f, old_string:$o, new_string:$n}}'
}
prompt_json() {  # prompt_json <cwd> <prompt>
  jq -n --arg d "$1" --arg p "$2" '{hook_event_name:"UserPromptSubmit", cwd:$d, prompt:$p}'
}

# check <name> <expect deny|allow|note|quiet|exit0|exit1> <output-or-exit-code> [must contain] [must not contain]
# Every output is also checked for every made-up value: a message must never echo one.
check() {
  local name=$1 expect=$2 out=$3 must=${4:-} mustnot=${5:-} got leak=""
  case "$expect" in
    deny|allow) got=allow; [[ "$out" == *'"permissionDecision": "deny"'* || "$out" == *'"permissionDecision":"deny"'* ]] && got=deny ;;
    note|quiet) got=quiet; [[ "$out" == *additionalContext* ]] && got=note ;;
    exit0|exit1) got="exit${out%%$'\n'*}" ;;
  esac
  for v in "$REAL_MAIL" "$REAL_MAIL2" "$AU_MOBILE" "$AU_MOBILE_INTL" "$AU_LANDLINE" "$SE_MOBILE" "$SE_MOBILE_INTL" \
           "$SE_LANDLINE" "Zorblatt" "Quexford" "ZQX"; do
    [[ "$out" == *"$v"* ]] && leak="$v"
  done
  if [[ "$got" == "$expect" && -z "$leak" ]] && { [[ -z "$must" ]] || [[ "$out" == *"$must"* ]]; } \
     && { [[ -z "$mustnot" ]] || [[ "$out" != *"$mustnot"* ]]; } && [[ "$out" != *'"decision"'*'"block"'* ]]; then
    PASS=$((PASS + 1)); echo "PASS  $name"
  else
    FAIL=$((FAIL + 1)); echo "FAIL  $name (expected $expect, got $got${leak:+, LEAKED A VALUE})"
    [[ -n "$leak" ]] || echo "$out" | sed 's/^/      /'
  fi
}

write_hook()  { write_json "$1" "$2" | "$GUARD" write; }
edit_hook()   { edit_json "$1" "$2" "$3" | "$GUARD" write; }
prompt_hook() { prompt_json "$1" "$2" | "$GUARD" prompt; }
staged()      { local out; out=$(cd "$1" && "$GUARD" staged 2>&1); printf '%s\n%s' "$?" "$out"; }
scan()        { local dir=$1 out; shift; out=$(cd "$dir" && "$GUARD" scan "$@" 2>&1); printf '%s\n%s' "$?" "$out"; }

# ── Write hook: what it flags ───────────────────────────────────────────────────────────────
d=$(new_repo w)

check "1. email denied, with kind and line number" deny \
  "$(write_hook "$d/spec/new_spec.rb" "line one
line two
contact: $REAL_MAIL")" "line 3: email address"

check "2. AU mobile denied" deny "$(write_hook "$d/spec/new_spec.rb" "call $AU_MOBILE")" "phone number"
check "3. AU mobile, +61 form, denied" deny "$(write_hook "$d/spec/new_spec.rb" "call $AU_MOBILE_INTL")" "phone number"
check "3b. phone in a tel: link denied" deny "$(write_hook "$d/app/views/x.html.erb" "<a href=\"tel:${AU_MOBILE_INTL// /}\">")" "phone number"
check "3c. phone ending a sentence denied" deny "$(write_hook "$d/spec/new_spec.rb" "Call $AU_MOBILE.")" "phone number"
check "4. AU landline denied" deny "$(write_hook "$d/spec/new_spec.rb" "call $AU_LANDLINE")" "phone number"
check "5. Swedish mobile denied" deny "$(write_hook "$d/spec/new_spec.rb" "ring $SE_MOBILE")" "phone number"
check "6. Swedish mobile, +46 form, denied" deny "$(write_hook "$d/spec/new_spec.rb" "ring $SE_MOBILE_INTL")" "phone number"
check "7. Swedish landline denied" deny "$(write_hook "$d/spec/new_spec.rb" "ring $SE_LANDLINE")" "phone number"
check "8. listed name denied, whole word, any case" deny \
  "$(write_hook "$d/app.rb" "worked at zorblatt industries for years")" "line 1: name from the private list"
check "9. single-word listed name denied" deny "$(write_hook "$d/app.rb" "client: Quexford")" "name from the private list"
check "10. case-sensitive entry (=) denied in its own case" deny "$(write_hook "$d/app.rb" "ran the ZQX rollout")" "name"
check "11. several finds: each kind and line, no value" deny \
  "$(write_hook "$d/app.rb" "a
$REAL_MAIL
b $SE_MOBILE
Quexford")" "line 4: name from the private list" "$REAL_MAIL"

# ── Write hook: what it must not flag ───────────────────────────────────────────────────────
check "12. example and noreply addresses allowed" allow "$(write_hook "$d/spec/new_spec.rb" \
  "alex@example.com a@b.example x@shop.test y@mail.example.org git@github.com noreply@github.com
12345+someone@users.noreply.github.com noreply@anthropic.com hello@bergstromdomain.com")"
check "13. made-up phone ranges allowed" allow "$(write_hook "$d/spec/new_spec.rb" \
  "0491 570 156, +61 491 570 159, (02) 5550 1234, 07 7010 9876, 070-174 06 05, 08-465 004 50")"
check "14. versions, dates, timestamps, ids allowed" allow "$(write_hook "$d/db/migrate/x.rb" \
  "ruby 4.0.10 rails 8.1.2 2026-12-19 20261219040012 v1.2.3 id 0412 port 8080 12:30 10.0.0.1 0.12.3
icon@2x.png pin \"@hotwired/stimulus\", to: \"stimulus@3.2.2/dist/stimulus.min.js\" 1234567890
Time.zone.parse(\"2026-03-14 10:30:00\") \"updated\": \"2025-07-01 08:15:59 +1000\" on 2026-02-09 03:04:05 UTC")"
check "15. part of a word is not a listed name" allow "$(write_hook "$d/app.rb" "Quexfordshire and zqx in lower case")"
check "16. git-ignored file allowed" allow "$(write_hook "$d/docs/private/notes.md" "$REAL_MAIL $AU_MOBILE Quexford")"
check "17. file outside the repo allowed" allow "$(write_hook "$WORK/outside/notes.md" "$REAL_MAIL")"
check "18. clean write allowed (no output)" allow "$(write_hook "$d/spec/new_spec.rb" "it works")"

# ── Write hook: only new text counts ────────────────────────────────────────────────────────
printf 'one\nowner: %s\nthree\n' "$REAL_MAIL" > "$d/spec/old_spec.rb"
check "19. edit next to an old value allowed" allow "$(edit_hook "$d/spec/old_spec.rb" "three" "three and four")"
check "20. edit keeping the old value allowed" allow \
  "$(edit_hook "$d/spec/old_spec.rb" "owner: $REAL_MAIL" "owner (old): $REAL_MAIL")"
check "21. edit adding a new value denied, with the file's line number" deny \
  "$(edit_hook "$d/spec/old_spec.rb" "three" "three
also: $REAL_MAIL2")" "line 4: email address"
check "22. rewrite keeping only the old value allowed" allow "$(write_hook "$d/spec/old_spec.rb" "owner: $REAL_MAIL")"
check "23. MultiEdit adding a value denied" deny "$(jq -n --arg f "$d/spec/old_spec.rb" --arg n "x $AU_MOBILE" \
  '{tool_name:"MultiEdit", tool_input:{file_path:$f, edits:[{old_string:"one", new_string:"uno"},{old_string:"three", new_string:$n}]}}' \
  | "$GUARD" write)" "phone number"

# ── Write hook: the allow file and the name list ────────────────────────────────────────────
ENTRY=$(cd "$d" && printf 'x %s\n' "$REAL_MAIL2" > spec/allowed_spec.rb && "$GUARD" allow-entry spec/allowed_spec.rb)
rm "$d/spec/allowed_spec.rb"   # so cases 25-27 write a new file, not one that already holds the value
check "24. allow-entry prints kind, a hash and a REASON slot, never the value" allow "$ENTRY" "email"
printf '%s\n' "${ENTRY/REASON?/made-up address the import spec needs}" > "$d/.claude/hooks/data-guard-allow.txt"
check "25. allowed value in its own file allowed" allow "$(write_hook "$d/spec/allowed_spec.rb" "y $REAL_MAIL2")"
check "26. the same value in another file denied" deny "$(write_hook "$d/spec/other_spec.rb" "y $REAL_MAIL2")" "email"
printf '%s\n' "${ENTRY/REASON?/}" > "$d/.claude/hooks/data-guard-allow.txt"
check "27. an allow line without a reason doesn't count" deny "$(write_hook "$d/spec/allowed_spec.rb" "y $REAL_MAIL2")" "email"

d2=$(new_repo nolist); rm "$d2/docs/private/data-guard-names.txt"
check "28. no name list: names not checked" allow "$(write_hook "$d2/app.rb" "client: Quexford")"
check "29. no name list: email still denied" deny "$(write_hook "$d2/app.rb" "$REAL_MAIL")" "email address"

# ── Write hook: fails open ──────────────────────────────────────────────────────────────────
check "30. garbage input allows" allow "$(printf 'not json' | "$GUARD" write)"
check "31. unknown tool allows" allow "$(jq -n '{tool_name:"Read", tool_input:{file_path:"/x"}}' | "$GUARD" write)"

# ── Prompt hook: notes, never blocks ────────────────────────────────────────────────────────
check "32. prompt with data gets a note with the kinds" note \
  "$(prompt_hook "$d" "my old boss at Zorblatt Industries, $REAL_MAIL, $AU_MOBILE")" "email address, phone number, name"
check "33. clean prompt: nothing" quiet "$(prompt_hook "$d" "add a spec for alex@example.com")"
check "34. garbage prompt input: nothing" quiet "$(printf '{' | "$GUARD" prompt)"

# ── Commit check (pre-commit) ───────────────────────────────────────────────────────────────
d=$(new_repo c)
printf 'one\nowner: %s\n' "$REAL_MAIL" > "$d/spec/old_spec.rb"
git -C "$d" add . && git -C "$d" commit -q -m old
check "35. clean staged change passes" exit0 "$(echo ok >> "$d/spec/a_spec.rb"; git -C "$d" add -A; staged "$d")"
check "36. edit beside an old value passes" exit0 "$(echo two >> "$d/spec/old_spec.rb"; git -C "$d" add -A; staged "$d")"
check "37. new value in a staged line stops the commit" exit1 \
  "$(printf 'call %s\n' "$SE_LANDLINE" >> "$d/spec/a_spec.rb"; git -C "$d" add -A; staged "$d")" "spec/a_spec.rb:3: phone number"
git -C "$d" reset -q --hard
check "38. force-added ignored file is still checked" exit1 \
  "$(printf 'Quexford\n' > "$d/docs/private/x.md"; git -C "$d" add -f docs/private/x.md; staged "$d")" "name from the private list"
git -C "$d" reset -q --hard
check "39. scanner failure stops the commit" exit1 "$(staged "$WORK")" "data-guard"

# ── Whole-repo scan, and this file ──────────────────────────────────────────────────────────
check "40. this test file and the scanner pass the scanner" exit0 \
  "$(scan "$REPO_ROOT" .claude/hooks/tests/data-guard.test.sh .claude/hooks/data-guard.sh)"
printf 'x %s\n' "$AU_MOBILE" > "$d/spec/b_spec.rb"; git -C "$d" add -A; git -C "$d" commit -q -m b
check "41. scan names file, line and kind of a tracked find" exit1 "$(scan "$d")" "spec/b_spec.rb:1: phone number"
check "42. scan skips ignored files" exit1 "$(printf '%s\n' "$REAL_MAIL" > "$d/docs/private/y.md"; scan "$d")" "" "docs/private"

# ── The pre-commit wiring ───────────────────────────────────────────────────────────────────
d=$(new_repo p); mkdir -p "$d/.githooks"
cp "$REPO_ROOT/.githooks/pre-commit" "$d/.githooks/"; cp "$GUARD" "$d/.claude/hooks/"
git -C "$d" config core.hooksPath .githooks
printf 'x %s\n' "$REAL_MAIL" > "$d/spec/c_spec.rb"; git -C "$d" add -A
out=$(git -C "$d" commit -q -m "add c" 2>&1); code=$?
check "43. pre-commit stops a commit with a new value" exit1 "$code
$out" "spec/c_spec.rb:1: email address"
printf 'x\n' > "$d/spec/c_spec.rb"; git -C "$d" add -A
out=$(git -C "$d" commit -q -m "add c" 2>&1); code=$?
check "44. pre-commit lets a clean commit through" exit0 "$code
$out"

# ── session-context.sh says when names aren't checked ───────────────────────────────────────
d=$(new_repo s)
ctx() { printf '{"cwd":"%s"}' "$1" | "$HOOKS/session-context.sh"; }
out=$(ctx "$d")
check "45. name list present: no warning" exit0 "0
$out" "" "names aren't"
rm "$d/docs/private/data-guard-names.txt"
check "46. name list missing: session start says names aren't checked" exit0 "0
$(ctx "$d")" "names aren't being checked"

echo; echo "$PASS passed, $FAIL failed"
[[ $FAIL -eq 0 ]]
