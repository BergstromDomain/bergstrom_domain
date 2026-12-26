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
# Forms the guard learnt in Core Snags group 11 (Snag #140)
AU_MOBILE_0061=$(phone "0061 4" "12 3" "45 680")
SE_MOBILE_0046=$(phone "0046 7" "0 123 4" "5 69")
AU_MOBILE_ZERO=$(phone "+61 (0)4" "12 3" "45 681")
AU_MOBILE_DOTS=$(phone 04 "12.3" "45.682")
SE_LANDLINE_SPACED=$(phone "08 1" "23 4" "5 67")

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

# leaks <output>: prints the first made-up value the output echoes, in any case, or as a phone number
# written another way (its digits with the spaces, dashes, dots, brackets and + taken out). Snag #143.
VALUES=("$REAL_MAIL" "$REAL_MAIL2" "$AU_MOBILE" "$AU_MOBILE_INTL" "$AU_LANDLINE" "$SE_MOBILE" "$SE_MOBILE_INTL"
        "$SE_LANDLINE" "$AU_MOBILE_0061" "$SE_MOBILE_0046" "$AU_MOBILE_ZERO" "$AU_MOBILE_DOTS" "$SE_LANDLINE_SPACED"
        "Zorblatt" "Quexford" "ZQX")
leaks() {
  local out=$1 lower squeezed v digits
  lower="${out,,}"; squeezed="${out//[ .()+-]/}"
  for v in "${VALUES[@]}"; do
    [[ "$lower" == *"${v,,}"* ]] && { printf '%s' "$v"; return; }
    digits="${v//[^0-9]/}"
    (( ${#digits} >= 8 )) && [[ "$squeezed" == *"$digits"* ]] && { printf '%s' "$v"; return; }
  done
}

# check <name> <expect deny|allow|note|quiet|exit0|exit1> <output-or-exit-code> [must contain] [must not contain]
# Every output is also checked for every made-up value: a message must never echo one.
check() {
  local name=$1 expect=$2 out=$3 must=${4:-} mustnot=${5:-} got leak=""
  case "$expect" in
    deny|allow) got=allow; [[ "$out" == *'"permissionDecision": "deny"'* || "$out" == *'"permissionDecision":"deny"'* ]] && got=deny ;;
    note|quiet) got=quiet; [[ "$out" == *additionalContext* ]] && got=note ;;
    exit0|exit1|exit2) got="exit${out%%$'\n'*}" ;;
  esac
  leak=$(leaks "$out")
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
# Case 40 scans copies in a throwaway repo, with a made-up list that doesn't hold this file's own
# test names, so it gives the same answer on every machine (Snag #144).
d40=$(new_repo selfscan); mkdir -p "$d40/.claude/hooks/tests"
printf '%s%s\n' Nobody 'shire Holdings' > "$d40/docs/private/data-guard-names.txt"
cp "$GUARD" "$d40/.claude/hooks/"; cp "$HOOKS/tests/data-guard.test.sh" "$d40/.claude/hooks/tests/"
git -C "$d40" add -A; git -C "$d40" commit -q -m copies
check "40. this test file and the scanner pass the scanner" exit0 \
  "$(scan "$d40" .claude/hooks/tests/data-guard.test.sh .claude/hooks/data-guard.sh)" "no personal data found"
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
check "47. hooks path not .githooks: session start says the commit check is off" exit0 "0
$(ctx "$d")" "pre-commit"
git -C "$d" config core.hooksPath .githooks
check "48. hooks path .githooks: no such line" exit0 "0
$(ctx "$d")" "" "pre-commit"

# ── Review round 1 (silent-failure-hunter): the commit check never passes what it didn't check ──
d=$(new_repo r)
check "49. UTF-16 text is read, not skipped" exit1 \
  "$(printf 'owner: %s\n' "$REAL_MAIL" | iconv -f UTF-8 -t UTF-16 > "$d/spec/export.csv"; git -C "$d" add -A; staged "$d")" \
  "spec/export.csv:1: email address"
git -C "$d" reset -q --hard
check "50. any other binary file stops the commit as not checked" exit1 \
  "$(printf 'a\0b %s\n' "$REAL_MAIL" > "$d/spec/cv.docx"; git -C "$d" add -A; staged "$d")" "spec/cv.docx: binary file, not checked"
git -C "$d" reset -q --hard
check "51. an image passes" exit0 "$(convert -size 4x4 xc:red -strip "$d/logo.png"; git -C "$d" add -A; staged "$d")"
git -C "$d" reset -q --hard
ENTRY=$(printf 'a\0b\n' > "$d/spec/cv.docx"; cd "$d" && "$GUARD" allow-entry spec/cv.docx)
check "52. allow-entry prints a binary line" exit0 "0
$ENTRY" "binary"
printf '%s\n' "${ENTRY/REASON?/made-up CV for the export spec}" > "$d/.claude/hooks/data-guard-allow.txt"
check "53. an allowed binary file passes" exit0 "$(git -C "$d" add -A; staged "$d")"
git -C "$d" reset -q --hard; rm -f "$d/.claude/hooks/data-guard-allow.txt"
ln -s spec/a_spec.rb "$d/link"; git -C "$d" add link; git -C "$d" commit -q -m link
check "54. a symlink turned into a file is checked" exit1 \
  "$(rm "$d/link"; printf '%s\n' "$REAL_MAIL" > "$d/link"; git -C "$d" add -A; staged "$d")" "link:1: email address"
git -C "$d" reset -q --hard
chmod 000 "$d/docs/private/data-guard-names.txt"
check "55. an unreadable name list stops the commit" exit1 \
  "$(echo ok >> "$d/spec/a_spec.rb"; git -C "$d" add -A; staged "$d")" "can't be read"
chmod 644 "$d/docs/private/data-guard-names.txt"; git -C "$d" reset -q --hard

printf 'x %s\n' "$REAL_MAIL" > "$d/spec/locked_spec.rb"; git -C "$d" add -A; git -C "$d" commit -q -m locked
chmod 000 "$d/spec/locked_spec.rb"
check "56. scan of a file it can't read fails, not clean" exit2 "$(scan "$d")" "data-guard"
chmod 644 "$d/spec/locked_spec.rb"
check "57. scan of a missing path fails" exit2 "$(scan "$d" spec/nope_spec.rb)" "not found"
check "58. scan of a directory checks the tracked files in it" exit1 "$(scan "$d" spec)" "spec/locked_spec.rb:1: email address"

out=$(write_json "$d/spec/new_spec.rb" "$REAL_MAIL" | TMPDIR="$WORK/no-such-dir" "$GUARD" write); code=$?
check "59. no temp dir: the write hook lets the write through" exit0 "$code
$out"
out=$(prompt_json "$d" "hi" | TMPDIR="$WORK/no-such-dir" "$GUARD" prompt); code=$?
check "60. no temp dir: the prompt hook stays quiet" exit0 "$code
$out"
out=$(cd "$d" && TMPDIR="$WORK/no-such-dir" "$GUARD" staged 2>&1); code=$?
check "61. no temp dir: the commit stops" exit1 "$code
$out" "data-guard"

# ── Review round 1 (pr-test-analyzer) ───────────────────────────────────────────────────────
d=$(new_repo t)
check "62. real number one comma after a made-up one denied" deny \
  "$(write_hook "$d/spec/n_spec.rb" "0491 570 156,$AU_MOBILE")" "phone number"
check "63. real number one space after a made-up one denied" deny \
  "$(write_hook "$d/spec/n_spec.rb" "0491 570 156 $SE_MOBILE")" "phone number"
check "64. the same in a commit stops it" exit1 \
  "$(printf '0491 570 156,%s\n' "$AU_MOBILE" > "$d/spec/n_spec.rb"; git -C "$d" add -A; staged "$d")" "spec/n_spec.rb:1: phone number"
git -C "$d" reset -q --hard; rm -f "$d/spec/n_spec.rb"

ENTRY=$(cd "$d" && printf 'x %s\n' "$REAL_MAIL2" > spec/allowed_spec.rb && "$GUARD" allow-entry spec/allowed_spec.rb)
rm "$d/spec/allowed_spec.rb"
printf '%s\n' "$ENTRY" > "$d/.claude/hooks/data-guard-allow.txt"
check "65. an allow line pasted with its REASON? placeholder doesn't count" deny \
  "$(write_hook "$d/spec/allowed_spec.rb" "y $REAL_MAIL2")" "email"
printf '%s\n' "${ENTRY/REASON?/made-up address the spec needs}" > "$d/.claude/hooks/data-guard-allow.txt"
check "66. an allowed value in another value's file: the other value is still denied" deny \
  "$(write_hook "$d/spec/allowed_spec.rb" "y $REAL_MAIL2 and $REAL_MAIL")" "email"
check "67. allow line lets a commit of that value at that path through" exit0 \
  "$(printf 'y %s\n' "$REAL_MAIL2" > "$d/spec/allowed_spec.rb"; git -C "$d" add -A; staged "$d")"
git -C "$d" commit -q -m allowed
check "68. the allowed value copied to another path stops the commit" exit1 \
  "$(cp "$d/spec/allowed_spec.rb" "$d/spec/moved_spec.rb"; git -C "$d" add -A; staged "$d")" "spec/moved_spec.rb:1: email address"
git -C "$d" reset -q --hard
check "69. scan honours the allow line" exit0 "$(scan "$d" spec/allowed_spec.rb)"
rm "$d/.claude/hooks/data-guard-allow.txt"

printf 'old: %s\n' "$REAL_MAIL" > "$d/spec/r_spec.rb"; git -C "$d" add -A; git -C "$d" commit -q -m r
check "70. a pure rename of a file with an old value passes" exit0 \
  "$(git -C "$d" mv spec/r_spec.rb spec/r2_spec.rb; staged "$d")"
check "71. a new value in the renamed file stops the commit at its line" exit1 \
  "$(printf 'new: %s\n' "$AU_MOBILE" >> "$d/spec/r2_spec.rb"; git -C "$d" add -A; staged "$d")" "spec/r2_spec.rb:2: phone number"
git -C "$d" reset -q --hard

check "72. NotebookEdit adding a value denied" deny "$(jq -n --arg f "$d/n.ipynb" --arg s "x = '$AU_MOBILE'" \
  '{tool_name:"NotebookEdit", tool_input:{notebook_path:$f, new_source:$s}}' | "$GUARD" write)" "phone number"

# The name list lives only in the main checkout; a worktree uses it.
git -C "$d" worktree add -q "$WORK/wt" -b wt 2>/dev/null
check "73. worktree: a listed name is denied with the main checkout's list" deny \
  "$(write_hook "$WORK/wt/app.rb" "client: Quexford")" "name from the private list"
check "74. worktree: a commit with a listed name stops" exit1 \
  "$(printf 'Quexford\n' > "$WORK/wt/app.rb"; git -C "$WORK/wt" add -A; staged "$WORK/wt")" "app.rb:1: name from the private list"
check "75. worktree: no warning at session start" exit0 "0
$(ctx "$WORK/wt")" "" "names aren't"
rm "$d/docs/private/data-guard-names.txt"
check "76. worktree: neither checkout has the list, so the warning shows" exit0 "0
$(ctx "$WORK/wt")" "names aren't being checked"

# ── Review round 2 (pr-test-analyzer) ───────────────────────────────────────────────────────
d=$(new_repo u)
late_nul() { yes 'plain text line of a long export' | head -c 300000; printf '\n\0\nowner: %s\n' "$REAL_MAIL"; }
check "77. a NUL byte after 300 KB of short lines: the commit stops" exit1 \
  "$(late_nul > "$d/spec/dump.sql"; git -C "$d" add -A; staged "$d")" "spec/dump.sql: binary file, not checked"
git -C "$d" commit -q -m dump 2>/dev/null; git -C "$d" add -A; git -C "$d" -c core.hooksPath=/dev/null commit -q -m dump
check "78. ...and scan reports it" exit1 "$(scan "$d")" "spec/dump.sql: binary file, not checked"
check "79. UTF-16 text still holding a NUL character is reported, not skipped" exit1 \
  "$(printf 'a\0b %s\n' "$REAL_MAIL" | iconv -f UTF-8 -t UTF-16 > "$d/spec/u16.csv"; git -C "$d" add -A; staged "$d")" "spec/u16.csv"
git -C "$d" reset -q --hard
ENTRY=$(printf 'a\0made-up\n' > "$d/spec/cv.docx"; cd "$d" && "$GUARD" allow-entry spec/cv.docx)
printf '%s\n' "${ENTRY/REASON?/made-up CV for the export spec}" > "$d/.claude/hooks/data-guard-allow.txt"
check "80. an allowed binary file passes while unchanged" exit0 "$(git -C "$d" add -A; staged "$d")"
check "81. ...and stops the commit once its content changes" exit1 \
  "$(printf 'a\0other content\n' > "$d/spec/cv.docx"; git -C "$d" add -A; staged "$d")" "spec/cv.docx: binary file, not checked"
git -C "$d" reset -q --hard; rm -f "$d/spec/cv.docx" "$d/.claude/hooks/data-guard-allow.txt"
check "82. scan of a folder with no tracked files fails, not clean" exit2 "$(scan "$d" docs/private)" "no tracked files"
ENTRY=$(printf 'x %s\n' "$REAL_MAIL2" > "$d/spec/al_spec.rb"; cd "$d" && "$GUARD" allow-entry spec/al_spec.rb)
mkdir -p "$d/.claude/hooks"   # case 80's reset --hard removed the folder with the staged allow file
printf '%s\n' "${ENTRY/REASON?/made-up}" > "$d/.claude/hooks/data-guard-allow.txt"
git -C "$d" add spec/al_spec.rb; git -C "$d" -c core.hooksPath=/dev/null commit -q -m al
check "83. scan with a ./ path honours the allow line" exit0 "$(scan "$d" ./spec/al_spec.rb)"
check "84. scan from a subfolder honours the allow line" exit0 "$(scan "$d/spec" al_spec.rb)"
git -C "$d" config core.hooksPath /somewhere/else/.githooks
check "85. hooks path pointing at another folder's .githooks: session start warns" exit0 "0
$(ctx "$d")" "pre-commit"
git -C "$d" config --unset core.hooksPath
check "86. hooks path unset: session start warns" exit0 "0
$(ctx "$d")" "pre-commit"

# ── Review round 2 (silent-failure-hunter) ──────────────────────────────────────────────────
d=$(new_repo v)
mv "$d/docs/private/data-guard-names.txt" "$d/docs/private/list.bak"; mkdir "$d/docs/private/data-guard-names.txt"
check "87. a name list that is a folder stops the commit" exit1 \
  "$(echo ok >> "$d/spec/a_spec.rb"; git -C "$d" add -A; staged "$d")" "can't be read"
rmdir "$d/docs/private/data-guard-names.txt"; git -C "$d" reset -q --hard
{ printf '\xef\xbb\xbf'; printf 'Zorblatt Industries\nQuexford\n'; } > "$d/docs/private/data-guard-names.txt"
check "88. a byte-order mark doesn't hide the list's first name" deny \
  "$(write_hook "$d/app.rb" "Zorblatt Industries")" "name from the private list"
printf 'x %s\n' "$REAL_MAIL" > "$d/spec/gone_spec.rb"; git -C "$d" add -A; git -C "$d" -c core.hooksPath=/dev/null commit -q -m gone
rm "$d/spec/gone_spec.rb"
check "89. scan says when tracked files are missing and weren't checked" exit2 "$(scan "$d")" "not checked"
git -C "$d" checkout -q -- spec/gone_spec.rb

# A merge that commits by itself runs pre-merge-commit, which runs the same check.
d=$(new_repo m); mkdir -p "$d/.githooks"
cp "$REPO_ROOT/.githooks/pre-commit" "$REPO_ROOT/.githooks/pre-merge-commit" "$d/.githooks/"; cp "$GUARD" "$d/.claude/hooks/"
git -C "$d" add -A; git -C "$d" -c core.hooksPath=/dev/null commit -q -m hooks
git -C "$d" switch -q -c side; printf 'x %s\n' "$AU_MOBILE" > "$d/spec/side_spec.rb"
git -C "$d" add -A; git -C "$d" -c core.hooksPath=/dev/null commit -q -m side
git -C "$d" switch -q main; echo more >> "$d/spec/a_spec.rb"; git -C "$d" commit -q -am more
git -C "$d" config core.hooksPath .githooks
out=$(git -C "$d" merge -q --no-edit side 2>&1); code=$?
check "90. a merge bringing in a new value is stopped" exit1 "$code
$out" "spec/side_spec.rb:1: phone number"

# ── Core Snags group 11 ─────────────────────────────────────────────────────────────────────
# Phone forms the guard learnt (Snag #140)
d=$(new_repo g11)
check "91. 0061 prefix denied" deny "$(write_hook "$d/spec/p_spec.rb" "call $AU_MOBILE_0061")" "phone number"
check "92. 0046 prefix denied" deny "$(write_hook "$d/spec/p_spec.rb" "ring $SE_MOBILE_0046")" "phone number"
check "93. +61 (0)4 form denied" deny "$(write_hook "$d/spec/p_spec.rb" "call $AU_MOBILE_ZERO")" "phone number"
check "94. dotted groups denied" deny "$(write_hook "$d/spec/p_spec.rb" "call $AU_MOBILE_DOTS")" "phone number"
check "95. Swedish landline with spaces only after the area code denied" deny \
  "$(write_hook "$d/spec/p_spec.rb" "ring $SE_LANDLINE_SPACED")" "phone number"
check "96. sms: link denied" deny "$(write_hook "$d/app/views/x.html.erb" "<a href=\"sms:${AU_MOBILE_INTL// /}\">")" "phone number"
check "97. callto: link denied" deny "$(write_hook "$d/app/views/x.html.erb" "<a href=\"callto:${AU_MOBILE_INTL// /}\">")" "phone number"
check "98. made-up ranges in the new forms still allowed" allow \
  "$(write_hook "$d/spec/p_spec.rb" "0061 491 570 156, +61 (0)491 570 157, 0491.570.158")"

# Known misses, pinned: a change here must be deliberate (Snag #140)
check "99. known miss: an address at a ccTLD that is also a file extension (.py) passes" allow \
  "$(write_hook "$d/spec/p_spec.rb" "$(mail studio madeup-agency.py)")"
check "100. known miss: a listed two-word name split over a line break passes" allow \
  "$(write_hook "$d/app.rb" $'Zorblatt\nIndustries')"
check "101. known false alarm: a zero-padded 10-digit ID starting 04 is denied" deny \
  "$(write_hook "$d/spec/p_spec.rb" "id: $(phone 04 000 00123)")" "phone number"

# No PCRE: only the phone check is off where the hooks fail open (Snag #136)
REAL_GREP=$(command -v grep)
NOPCRE="$WORK/nopcre"; mkdir -p "$NOPCRE"
printf '#!/bin/bash\nfor a in "$@"; do [[ "$a" == -* && "$a" != --* && "$a" == *P* ]] && { echo "grep: -P is not supported here" >&2; exit 2; }; done\nexec %q "$@"\n' "$REAL_GREP" > "$NOPCRE/grep"
chmod +x "$NOPCRE/grep"
check "102. no PCRE: the write hook still denies an email" deny \
  "$(write_json "$d/spec/n_spec.rb" "$REAL_MAIL" | PATH="$NOPCRE:$PATH" "$GUARD" write)" "email address"
check "103. no PCRE: the write hook still denies a listed name" deny \
  "$(write_json "$d/app.rb" "client: Quexford" | PATH="$NOPCRE:$PATH" "$GUARD" write)" "name from the private list"
out=$(cd "$d" && echo ok >> spec/a_spec.rb && git add -A && PATH="$NOPCRE:$PATH" "$GUARD" staged 2>&1); code=$?
check "104. no PCRE: the commit check stops and says why" exit1 "$code
$out" "-P is not supported"
check "104b. ...with the commit check's own stop line" exit1 "$code
$out" "the check itself failed"
git -C "$d" reset -q --hard
out=$(printf '{"cwd":"%s"}' "$d" | PATH="$NOPCRE:$PATH" "$HOOKS/session-context.sh"); code=$?
check "105. no PCRE: session start says phone numbers aren't checked on writes" exit0 "$code
$out" "phone numbers aren't checked"
out=$(ctx "$d"); code=$?
check "106. with PCRE: no such line" exit0 "$code
$out" "# Session context" "PCRE"
check "106b. no PCRE: a phone number isn't checked on writes (the documented trade-off)" allow \
  "$(write_json "$d/spec/n_spec.rb" "call $AU_MOBILE" | PATH="$NOPCRE:$PATH" "$GUARD" write)"
check "106c. no PCRE: the prompt hook still notes an email" note \
  "$(prompt_json "$d" "mail $REAL_MAIL" | PATH="$NOPCRE:$PATH" "$GUARD" prompt)" "email address"

# Image metadata (Snag #137). The cases make images with ImageMagick 6's convert.
command -v convert >/dev/null || { FAIL=$((FAIL + 1)); echo "FAIL  ImageMagick's convert is missing: cases 107-112 and 123-128 can't run"; }
convert -size 4x4 xc:red -set comment "made for client Quexford" "$d/logo.png"
check "107. a listed name in a PNG's text stops the commit" exit1 \
  "$(git -C "$d" add -A; staged "$d")" "logo.png: name from the private list in the image metadata"
git -C "$d" reset -q --hard; rm -f "$d/logo.png"
convert -size 4x4 xc:blue -strip -set comment "owner $REAL_MAIL" "$d/photo.jpg"
{ convert -size 4x4 xc:green png:-; printf '<x:xmpmeta xmlns:x="adobe:ns:meta/"><dc:creator>%s</dc:creator></x:xmpmeta>' "$REAL_MAIL2"; } > "$d/xmp.png"
git -C "$d" add -A; git -C "$d" commit -q -m images
out=$(scan "$d")
check "108. scan reports an email in a JPEG comment" exit1 "$out" "photo.jpg: email address in the image metadata"
check "109. scan reports an email in an XMP packet" exit1 "$out" "xmp.png: email address in the image metadata"
out=$(cd "$d" && DATA_GUARD_IDENTIFY=no-such-identify "$GUARD" scan 2>&1); code=$?   # every image, not checked
check "110. without identify, an image with metadata is reported as not checked" exit1 "$code
$out" "photo.jpg: image metadata, not checked"
git -C "$d" rm -q photo.jpg xmp.png; git -C "$d" commit -q -m gone
convert -size 4x4 xc:red -set comment "made with a drawing app" "$d/plain.png"
check "111. image metadata with nothing in it passes" exit0 "$(git -C "$d" add -A; staged "$d")"
out=$(git -C "$d" add -A; cd "$d" && DATA_GUARD_IDENTIFY=no-such-identify "$GUARD" staged 2>&1); code=$?
check "112. ...but without identify the commit stops: it can't be checked" exit1 "$code
$out" "plain.png: image metadata, not checked"
git -C "$d" reset -q --hard; rm -f "$d/plain.png"

# Paths (Snag #138)
printf 'x %s\n' "$REAL_MAIL" > "$d/spec/a"$'\t'"b_spec.rb"; git -C "$d" add -A; git -C "$d" commit -q -m tab
check "113. a tracked path holding a tab keeps its finds in scan" exit1 "$(scan "$d")" 'spec/a\tb_spec.rb:1: email address'
git -C "$d" rm -q -- "spec/a"$'\t'"b_spec.rb"; git -C "$d" commit -q -m untab

# The commit check, more ways in (Snag #141)
printf 'x %s\n' "$AU_MOBILE" > "$d/spec/idx_spec.rb"; git -C "$d" add -A; printf 'x\n' > "$d/spec/idx_spec.rb"
check "114. the staged copy is checked, not the working tree" exit1 "$(staged "$d")" "spec/idx_spec.rb:1: phone number"
git -C "$d" reset -q --hard; rm -f "$d/spec/idx_spec.rb"
fresh="$WORK/fresh"; git init -q -b main "$fresh"; git -C "$fresh" config core.hooksPath /dev/null
printf 'x %s\n' "$REAL_MAIL" > "$fresh/first.md"; git -C "$fresh" add -A
check "115. the first commit (no HEAD yet) is checked" exit1 "$(staged "$fresh")" "first.md:1: email address"
printf 'x %sTAIL\n' "$(phone 04 "12 3")" > "$d/spec/edge_spec.rb"; git -C "$d" add -A; git -C "$d" commit -q -m edge
check "116. an edit that completes a number across its boundary passes the write hook (known)" allow \
  "$(edit_hook "$d/spec/edge_spec.rb" "TAIL" "45 678")"
check "117. ...and the commit check stops it" exit1 \
  "$(sed -i 's/TAIL/45 678/' "$d/spec/edge_spec.rb"; git -C "$d" add -A; staged "$d")" "spec/edge_spec.rb:1: phone number"
git -C "$d" reset -q --hard
check "118. an edit whose old_string isn't in the file is still checked" deny \
  "$(edit_hook "$d/spec/edge_spec.rb" "not in the file" "x $AU_MOBILE")" "phone number"
dp=$(new_repo nopre); mkdir -p "$dp/.githooks"; cp "$REPO_ROOT/.githooks/pre-commit" "$dp/.githooks/"
git -C "$dp" config core.hooksPath .githooks; echo more >> "$dp/spec/a_spec.rb"; git -C "$dp" add -A
out=$(git -C "$dp" commit -q -m more 2>&1); code=$?
check "119. pre-commit without data-guard.sh stops the commit" exit1 "$code
$out" "missing or not executable"

# Allow lines are for made-up values (Snag #139)
ENTRY=$(cd "$d" && printf 'x %s\n' "$REAL_MAIL2" > spec/al2_spec.rb && "$GUARD" allow-entry spec/al2_spec.rb)
check "120. allow-entry says allow lines are for made-up values only" allow "$ENTRY" "made-up values only"
rm -f "$d/spec/al2_spec.rb"

# The leak check itself (Snag #143)
lk() { if [[ -n "$(leaks "$2")" ]]; then PASS=$((PASS + 1)); echo "PASS  $1"; else FAIL=$((FAIL + 1)); echo "FAIL  $1"; fi; }
lk "121. the leak check catches a name in another case" "found quexford here"
lk "122. the leak check catches a phone number written as digits only" "x ${AU_MOBILE//[^0-9]/} y"

# ── Core Snags group 11, review round 1 ─────────────────────────────────────────────────────
d=$(new_repo r1)
# jpeg_with_exif <out> <artist>: a JPEG with an EXIF block (Model, DateTime, Artist), written by hand
jpeg_with_exif() {
  convert -size 4x4 xc:blue -strip "$WORK/base.jpg"
  python3 - "$WORK/base.jpg" "$1" "$2" <<'PY'
import struct, sys
src, out, artist = sys.argv[1:4]
entries = [(0x0110, b"Camera X100\0"), (0x0132, b"2026:12:27 10:30:00\0"), (0x013B, artist.encode() + b"\0")]
off = 8 + 2 + len(entries) * 12 + 4
body = data = b""
for tag, val in entries:
    body += struct.pack("<HHII", tag, 2, len(val), off + len(data)); data += val
tiff = b"II*\0" + struct.pack("<I", 8) + struct.pack("<H", len(entries)) + body + struct.pack("<I", 0) + data
app1 = b"Exif\0\0" + tiff
j = open(src, "rb").read()
open(out, "wb").write(j[:2] + b"\xff\xe1" + struct.pack(">H", len(app1) + 2) + app1 + j[2:])
PY
}
jpeg_with_exif "$d/exif.jpg" "Studio Quexford"
check "123. a listed name in a JPEG's EXIF Artist stops the commit" exit1 \
  "$(git -C "$d" add -A; staged "$d")" "exif.jpg: name from the private list in the image metadata"
git -C "$d" reset -q --hard; rm -f "$d/exif.jpg"
jpeg_with_exif "$d/camera.jpg" "Studio"
check "124. an ordinary photo's EXIF (camera, date and time) passes" exit0 "$(git -C "$d" add -A; staged "$d")"
git -C "$d" reset -q --hard; rm -f "$d/camera.jpg"
convert -size 4x4 xc:red -strip -set comment "drawn by Quexford" "$d/anim.gif"
check "125. a listed name in a GIF comment stops the commit" exit1 \
  "$(git -C "$d" add -A; staged "$d")" "anim.gif: name from the private list in the image metadata"
git -C "$d" reset -q --hard; rm -f "$d/anim.gif"
printf '2#80#By-line="%s"\n' "$REAL_MAIL" > "$WORK/iptc.txt"
convert -size 4x4 xc:blue -strip "$WORK/iptc_base.jpg"; convert "$WORK/iptc_base.jpg" -profile "8BIMTEXT:$WORK/iptc.txt" "$d/byline.jpg"
check "126. an email in a JPEG's IPTC By-line stops the commit" exit1 \
  "$(git -C "$d" add -A; staged "$d")" "byline.jpg: email address in the image metadata"
git -C "$d" reset -q --hard; rm -f "$d/byline.jpg"
convert "$WORK/iptc_base.jpg" -profile "8BIMTEXT:$WORK/iptc.txt" "$WORK/byline2.jpg"; convert "$WORK/byline2.jpg" "$d/byline.png"
check "126b. the same IPTC kept compressed in a PNG stops the commit" exit1 \
  "$(git -C "$d" add -A; staged "$d")" "byline.png: email address in the image metadata"
git -C "$d" reset -q --hard; rm -f "$d/byline.png"
convert -size 4x4 xc:red -strip "$d/plain2.png"
out=$(git -C "$d" add -A; cd "$d" && DATA_GUARD_CONVERT=false "$GUARD" staged 2>&1); code=$?
check "126c. when convert fails (not just 'no IPTC'), the image isn't checked and says so" exit1 "$code
$out" "plain2.png: image metadata, not checked"
git -C "$d" reset -q --hard; rm -f "$d/plain2.png"
printf 'RIFF\0\0\0\0WEBPVP8 broken' > "$d/broken.webp"
check "127. an image ImageMagick can't read stops the commit as not checked, saying why" exit1 \
  "$(git -C "$d" add -A; staged "$d")" "broken.webp: image metadata, not checked"
git -C "$d" reset -q --hard; rm -f "$d/broken.webp"
convert -size 4x4 xc:red -strip "$d/bare.png"
out=$(git -C "$d" add -A; cd "$d" && DATA_GUARD_CONVERT=no-such-convert "$GUARD" staged 2>&1); code=$?
check "128. without convert, even a bare image stops the commit as not checked" exit1 "$code
$out" "bare.png: image metadata, not checked"
git -C "$d" reset -q --hard; rm -f "$d/bare.png"

# Fonts: only a real font passes unread
{ printf 'wOFF\0\0'; printf 'designer %s\n' "$REAL_MAIL"; } > "$d/brand.woff"
check "129. a real font (by its first bytes) passes unread" exit0 "$(git -C "$d" add -A; staged "$d")"
git -C "$d" reset -q --hard; rm -f "$d/brand.woff"
{ printf 'PK\3\4\0\0'; printf 'x %s\n' "$REAL_MAIL"; } > "$d/renamed.ttf"
check "130. an archive renamed to .ttf stops the commit as binary" exit1 \
  "$(git -C "$d" add -A; staged "$d")" "renamed.ttf: binary file, not checked"
git -C "$d" reset -q --hard; rm -f "$d/renamed.ttf"

# Paths and phone forms
printf 'x %s\n' "$REAL_MAIL" > "$d/spec/a"$'\t'"c_spec.rb"
check "131. a staged path holding a tab is named" exit1 "$(git -C "$d" add -A; staged "$d")" 'spec/a\tc_spec.rb:1: email address'
git -C "$d" reset -q --hard; rm -f "$d/spec/a"$'\t'"c_spec.rb"
printf 'x %s\n' "$REAL_MAIL" > "$d/spec/a:b_spec.rb"; git -C "$d" add -A; git -C "$d" commit -q -m colon
check "132. a tracked path holding a colon is named whole in scan" exit1 "$(scan "$d")" "spec/a:b_spec.rb:1: email address"
git -C "$d" rm -q -- "spec/a:b_spec.rb"; git -C "$d" commit -q -m uncolon
check "133. dotted numbers that aren't phone numbers pass: an address, a version, a date" allow \
  "$(write_hook "$d/spec/p_spec.rb" "host 10.0.0.1, version 1.04.123.456, on 08.12.2026")"
check "134. a dotted AU landline denied" deny "$(write_hook "$d/spec/p_spec.rb" "call $(phone 07.3 123.4 567)")" "phone number"
check "135. a made-up 0046 number passes" allow "$(write_hook "$d/spec/p_spec.rb" "ring 0046 70 174 06 12")"
printf 'old: %s\n' "$AU_MOBILE_INTL" > "$d/spec/same_spec.rb"; git -C "$d" add -A; git -C "$d" commit -q -m same
check "136. the same number already in the file, written as 0061, counts as old" allow \
  "$(edit_hook "$d/spec/same_spec.rb" "old:" "again: $(phone "0061 4" "12 3" "45 679") old:")"
ENTRY=$(cd "$d" && printf 'nothing here\n' > spec/clean_spec.rb && "$GUARD" allow-entry spec/clean_spec.rb)
check "137. allow-entry prints nothing for a clean file, not even the warning" allow "$ENTRY" "" "made-up values"
rm -f "$d/spec/clean_spec.rb"

echo; echo "$PASS passed, $FAIL failed"
[[ $FAIL -eq 0 ]]
