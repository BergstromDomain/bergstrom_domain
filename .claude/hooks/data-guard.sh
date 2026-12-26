#!/bin/bash
# .claude/hooks/data-guard.sh
#
# Hook 8, the data guard (Step 3i). Keeps personal data out of the public repo: email
# addresses, Australian and Swedish phone numbers, and the names on Nik's private list
# (employers, clients, colleagues). One script holds the rules for every place it runs:
#
#   data-guard.sh write          PreToolUse hook on Edit, Write, MultiEdit, NotebookEdit (stdin: the
#                                hook's JSON). Denies a write that adds any, naming the line and kind.
#                                Fails open: on any error of its own it lets the write through.
#   data-guard.sh prompt         UserPromptSubmit hook. Never blocks; when the prompt holds any, adds
#                                a note telling Claude not to copy them into a file. Fails open.
#   data-guard.sh staged         .githooks/pre-commit. Exit 1 (commit stopped) when the staged files
#                                add any, or when the check itself fails: the commit is the last stop
#                                before the repo goes public.
#   data-guard.sh scan [path…]   Whole-repo check of the tracked files (or the paths given). Exit 1
#                                on a find, 2 when the check fails.
#   data-guard.sh allow-entry F  Prints an allow line for each find in file F, for Nik to fill in
#                                the reason and paste into .claude/hooks/data-guard-allow.txt.
#
# Rules
# - Messages name the file, the line and the kind of data, never the value itself.
# - Only new text counts: a value the file already held (on disk for a write, at HEAD for a
#   commit, at the old path for a renamed file) doesn't block.
# - Writes to git-ignored files and files outside a git repo are let through (docs/private/
#   is git-ignored). A commit checks every staged file, a force-added ignored one included.
# - The name list is docs/private/data-guard-names.txt: one name per line, matched as a whole
#   word in any case; a line starting with = is matched in that case only (=ABC for a short
#   abbreviation that is also an ordinary word in lower case); # starts a comment. It is
#   git-ignored and written by Nik: never commit it, print it or read it out. In a worktree,
#   the main checkout's copy is used. Without it, emails and phone numbers are still checked.
# - Exceptions: a line in .claude/hooks/data-guard-allow.txt (committed, added by Nik):
#     <path from repo root><TAB><email|phone|name><TAB><hash><TAB><reason>
#   allow-entry prints the first three fields; a line with no reason doesn't count.
#   Allow lines are for made-up values only: the hash is a plain sha256, which can be reversed for a
#   phone number in seconds, so an allow line for a real value would publish it (Snag #139).
#
# Allowed without an exception: addresses at example.com/.org/.net (and their subdomains),
# *.example, *.test, bergstromdomain.com, git@github.com, noreply@github.com,
# *@users.noreply.github.com, noreply@anthropic.com; and the made-up phone ranges below.
#
# Matching runs under LC_ALL=C, so no file is skipped for an odd byte; the cost is that a
# listed name with a non-ASCII letter (Å, Ä, Ö) is matched in its listed case only. A binary file
# (a NUL byte) can't be read as text: UTF-16 text is converted and read; an image's metadata (PNG
# text chunks, JPEG and GIF comments, EXIF, IPTC, XMP) is read with ImageMagick and checked like text
# (without ImageMagick, every image stops a commit as not checked); a real font (by its first bytes)
# passes unread (vendor files whose name tables hold the foundry's own contacts); any other binary
# file stops a commit (and is reported by scan) unless it has an allow line. Known limit: only what
# ImageMagick decodes is read, so bytes after an image's end marker, private PNG chunks, unknown
# JPEG segments and EXIF MakerNotes aren't (Snag #182).
#
# Phone numbers need grep -P (PCRE). Without it the write and prompt hooks still check emails and
# names and only skip phone numbers (session-context.sh says so); the commit check and scan stop.

set -u
set -o pipefail
export LC_ALL=C

MODE="${1:-}"
[[ $# -gt 0 ]] && shift

NAMES_REL="docs/private/data-guard-names.txt"
ALLOW_REL=".claude/hooks/data-guard-allow.txt"

# Made-up phone ranges, as prefixes of the national number (+61 / +46 replaced by 0, digits only).
# From the regulators' lists for films and books, written down from memory on 2026-12-19:
# confirm against acma.gov.au ("Phone numbers for use in TV shows, films and creative works") and
# pts.se ("Telefonnummer för fiktion") before relying on an exact boundary.
#   Australia (ACMA): mobile 0491 570 xxx–0491 579 xxx; landline 0X 5550 xxxx and 0X 7010 xxxx
#   Sweden (PTS):     070-174 06 xx, 031-390 06 xx, 040-628 04 xx, 08-465 004 xx, 0980-319 2xx
FAKE_PHONE_PREFIXES=(
  049157 025550 027010 035550 037010 075550 077010 085550 087010
  07017406 03139006 04062804 08465004 09803192
)

EMAIL_RE='[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}'
# A number can't follow a digit, letter, "-", ".", ":" or "/" (so 2026-03-14 10:30 isn't one), except
# "tel:", nor run on into "-", ":", "/" or a digit or letter. Both checks are zero-width look-arounds
# (grep -P), so a number one character after another number is still found.
# Groups may be split by a space, "-" or "." (dotted groups); the country code may be +61/+46 or
# 0061/0046, and may be followed by "(0)"; tel:, sms: and callto: links count (Snag #140).
PRE='(?:(?<=tel:|sms:|callto:)|(?<![0-9A-Za-z_.:/+-]))'
POST='(?![0-9A-Za-z_:/-])'
AU='(?:\+61|0061)[ -]?(?:\(0\)[ -]?)?'
SE='(?:\+46|0046)[ -]?(?:\(0\)[ -]?)?'
PHONE_ALTS=(
  "(?:${AU}4[0-9]{2}|04[0-9]{2})[ .-]?[0-9]{3}[ .-]?[0-9]{3}"                               # AU mobile
  "(?:${AU}[2378]|\\(0[2378]\\)|0[2378])[ .-]?[0-9]{4}[ .-]?[0-9]{4}"                        # AU landline
  "(?:${SE}7[02369]|07[02369])[ .-]?[0-9]{3}[ .-]?[0-9]{2}[ .-]?[0-9]{2}"                   # SE mobile
  "(?:${SE}[1-9][0-9]{0,2}[ -]?|0[1-9][0-9]{0,2}-[ ]?)[0-9]{2,3}(?:[ ]?[0-9]{2,3}){1,2}"    # SE landline
  '0[1-9][0-9]{0,2} [0-9]{2,3} [0-9]{2} [0-9]{2}'                                         # SE landline, spaces only after the area code
)
PHONE_RE="$PRE(?:$(IFS='|'; printf '%s' "${PHONE_ALTS[*]}"))$POST"
# What looks like an address but is a file (icon@2x.png, lib@1.2.3.min.js).
FILE_TLDS=" js mjs css scss map png jpg jpeg gif svg webp ico rb erb haml yml yaml json md txt html htm xml sh py ts tsx "

declare -A KIND_LABEL=([email]="email address" [phone]="phone number" [name]="name from the private list"
                       [binary]="binary file, not checked" [image]="image metadata, not checked")
# Images: their metadata is read (see the header). Fonts pass unread.
IMAGE_EXTS=" png jpg jpeg gif webp ico "
FONT_EXTS=" woff woff2 ttf otf "

# ImageMagick's identify and convert read image metadata. DATA_GUARD_IDENTIFY / DATA_GUARD_CONVERT name
# other commands (the tests point them at ones that don't exist, to check what happens without them).
IDENTIFY="${DATA_GUARD_IDENTIFY:-identify}"
CONVERT="${DATA_GUARD_CONVERT:-convert}"

# grep -P (PCRE) is needed for phone numbers only.
PCRE_OK=1
printf 'x\n' | command grep -q -P 'x' 2>/dev/null || PCRE_OK=0

# No temp dir: the write and prompt hooks fail open, the commit stops, the rest fail.
if ! TMP=$(mktemp -d 2>/dev/null); then
  case "$MODE" in
    write|prompt) exit 0 ;;
    staged) echo "data-guard.sh (hook 8): the check itself failed (no temp directory), so the commit is stopped." >&2; exit 1 ;;
    *) echo "data-guard.sh: no temp directory" >&2; exit 2 ;;
  esac
fi
trap 'rm -rf "$TMP"' EXIT

# grep that treats "no match" (1) as success and only a real error (2) as failure.
g() { command grep "$@"; local s=$?; (( s <= 1 )) || return "$s"; return 0; }

# ── Setup per repo ──────────────────────────────────────────────────────────────────────────
NAMES_FILE=""        # the list in use, "" when there is none
NAMES_UNREADABLE=""  # set when a list exists but can't be read
ALLOW_KEYS=()        # "path<TAB>kind<TAB>hash"
declare -A ALLOW_PATH=()

load_names() {       # load_names <repo root>: splits the list into case-insensitive and case-sensitive files
  local root=$1 common main line
  : > "$TMP/names_ci"; : > "$TMP/names_cs"; NAMES_FILE=""; NAMES_UNREADABLE=""
  if [[ -e "$root/$NAMES_REL" ]]; then
    NAMES_FILE="$root/$NAMES_REL"
  else
    common=$(git -C "$root" rev-parse --path-format=absolute --git-common-dir 2>/dev/null) || common=""
    main=$(dirname "$common")
    [[ -n "$common" && -e "$main/$NAMES_REL" ]] && NAMES_FILE="$main/$NAMES_REL"
  fi
  [[ -n "$NAMES_FILE" ]] || return 0
  if [[ ! -f "$NAMES_FILE" || ! -r "$NAMES_FILE" ]] || ! cat -- "$NAMES_FILE" > "$TMP/names_raw" 2>/dev/null \
     || has_nul "$TMP/names_raw"; then
    NAMES_UNREADABLE=$NAMES_FILE; NAMES_FILE=""; return 0
  fi
  local first=1
  while IFS= read -r line || [[ -n "$line" ]]; do
    if (( first )); then line="${line#$'\xef\xbb\xbf'}"; first=0; fi
    line="${line%$'\r'}"
    line="${line#"${line%%[![:space:]]*}"}"; line="${line%"${line##*[![:space:]]}"}"
    [[ -z "$line" || "$line" == \#* ]] && continue
    if [[ "$line" == =* ]]; then printf '%s\n' "${line#=}" >> "$TMP/names_cs"
    else printf '%s\n' "$line" >> "$TMP/names_ci"; fi
  done < "$TMP/names_raw"
}

load_allow() {       # load_allow <repo root>
  local root=$1 path kind hash reason
  ALLOW_KEYS=(); ALLOW_PATH=()
  [[ -r "$root/$ALLOW_REL" ]] || return 0
  while IFS=$'\t' read -r path kind hash reason || [[ -n "$path" ]]; do
    [[ -z "$path" || "$path" == \#* ]] && continue
    reason="${reason//[[:space:]]/}"
    [[ -n "$kind" && -n "$hash" && -n "$reason" && "$reason" != "REASON?" ]] || continue
    ALLOW_KEYS+=("$path"$'\t'"$kind"$'\t'"$hash"); ALLOW_PATH["$path"]=1
  done < "$root/$ALLOW_REL"
}

has_nul() { [[ $(tr -dc '\000' < "$1" | head -c1 | wc -c) -gt 0 ]]; }   # works without grep -P

value_hash() { printf '%s:%s' "$1" "$2" | sha256sum | cut -c1-16; }   # value_hash <kind> <normalised value>

allowed_by_file() {  # allowed_by_file <path> <kind> <norm>
  [[ -n "${ALLOW_PATH[$1]:-}" ]] || return 1
  local key="$1"$'\t'"$2"$'\t'"$(value_hash "$2" "$3")" k
  for k in "${ALLOW_KEYS[@]}"; do [[ "$k" == "$key" ]] && return 0; done
  return 1
}

# ── Finding ─────────────────────────────────────────────────────────────────────────────────
# find_in <label> <file>…  -> "label<TAB>line<TAB>kind<TAB>normalised value" for every find that
# isn't one of the built-in exceptions. With one file the label names it; with several, label "-"
# keeps each file's own path. Values stay inside this script: callers print only line and kind.
find_in() {
  local label=$1; shift
  local args=(-a -H -n -o -Z) rc=0
  : > "$TMP/raw_email"; : > "$TMP/raw_phone"; : > "$TMP/raw_name"
  g "${args[@]}" -E -e "$EMAIL_RE" -- "$@" > "$TMP/raw_email" || rc=2
  if (( PCRE_OK )); then
    g "${args[@]}" -P -e "$PHONE_RE" -- "$@" > "$TMP/raw_phone" || rc=2
  else
    # Without PCRE only the hooks that fail open go on (emails and names still count); the commit
    # check, scan and allow-entry stop rather than pass what they didn't check (Snag #136).
    case "$MODE" in write|prompt) ;; *) echo "data-guard.sh: grep has no -P (PCRE), so phone numbers can't be checked" >&2; rc=2 ;; esac
  fi
  if [[ -s "$TMP/names_ci" ]]; then g "${args[@]}" -i -w -F -f "$TMP/names_ci" -- "$@" >> "$TMP/raw_name" || rc=2; fi
  if [[ -s "$TMP/names_cs" ]]; then g "${args[@]}" -w -F -f "$TMP/names_cs" -- "$@" >> "$TMP/raw_name" || rc=2; fi
  (( rc == 0 )) || return 2
  # grep -Z ends the file name with a NUL, so a path holding a tab or a colon is read whole (Snag #138).
  # A tab in a path is shown as \t: the finds below are tab-separated.
  local kind file rest line raw norm
  for kind in email phone name; do
    while IFS= read -r -d '' file && IFS= read -r rest; do
      line="${rest%%:*}"; raw="${rest#*:}"
      norm=$(normalise "$kind" "$raw") || continue
      [[ "$label" == "-" ]] || file=$label
      file="${file//$'\t'/\\t}"
      printf '%s\t%s\t%s\t%s\n' "$file" "$line" "$kind" "$norm"
    done < "$TMP/raw_$kind"
  done | sort -u -t$'\t' -k1,1 -k2,2n -k3,3 -k4,4
}

# find_any <label> <file>…  -> like find_in, for files that may be binary (staged, scan, allow-entry).
# A file is binary when it holds a NUL byte anywhere (grep -I only looks at its first buffer, so a
# late NUL would hide the rest). UTF-16 text (with a byte-order mark) is converted and read, unless
# it still holds a NUL; an image is let through; any other binary file becomes a "binary" find
# whose value is a hash of its bytes, so an allow line covers that content only.
find_any() {
  local label=$1; shift
  local f name text=() rc=0
  declare -A isbin=()
  # Files holding a NUL byte anywhere, read NUL-separated so a path with a newline is kept whole.
  g -l -Z -a -P -e '\x00' -- "$@" > "$TMP/binlist" || return 2
  while IFS= read -r -d '' f; do isbin["$f"]=1; done < "$TMP/binlist"
  for f in "$@"; do [[ -n "${isbin[$f]:-}" ]] || text+=("$f"); done
  if (( ${#text[@]} )); then find_in "$label" "${text[@]}" || return 2; fi
  for f in "${!isbin[@]}"; do
    name=$f; [[ "$label" == "-" ]] || name=$label
    name="${name//$'\t'/\\t}"   # finds are tab-separated, as in find_in
    if is_utf16 "$f" && iconv -f UTF-16 -t UTF-8 "$f" > "$TMP/utf8" 2>/dev/null && ! has_nul "$TMP/utf8"; then
      find_in "$name" "$TMP/utf8" || rc=2
      continue
    fi
    local ext="${name##*.}"; ext="${ext,,}"
    # A font passes unread only when its first bytes say it is one; a renamed file is binary.
    [[ "$name" == *.* && "$FONT_EXTS" == *" $ext "* ]] && is_font "$f" && continue
    if [[ "$name" == *.* && "$IMAGE_EXTS" == *" $ext "* ]]; then
      image_metadata "$name" "$f" || rc=2
      continue
    fi
    printf '%s\t0\tbinary\t%s\n' "$name" "$(sha256sum < "$f" | cut -c1-16)"
  done
  return "$rc"
}

is_font() {   # wOFF, wOF2, TrueType (00 01 00 00 or "true") or OpenType ("OTTO") at byte 0
  local magic; magic=$(head -c4 -- "$1" | od -An -tx1 | tr -d ' \n')
  [[ "$magic" == 774f4646 || "$magic" == 774f4632 || "$magic" == 00010000 || "$magic" == 74727565 || "$magic" == 4f54544f ]]
}

# image_metadata <name> <file>: checks the text an image carries like any text, with line 0 (describe
# says "in the image metadata"): every property identify prints for every frame (PNG text chunks,
# JPEG and GIF comments, EXIF), IPTC (By-line, Contact…) and XMP, plain or compressed. Without
# identify and convert, or when either can't read it, an image is an "image" find (its bytes hashed, like a binary file), so the
# commit stops until it's checked or allowed. identify's own error is shown, not hidden (Snag #137).
image_metadata() {
  local name=$1 f=$2 coder
  if ! command -v "$IDENTIFY" >/dev/null 2>&1 || ! command -v "$CONVERT" >/dev/null 2>&1; then
    image_not_checked "$name" "$f" "no ImageMagick"; return 0
  fi
  if ! "$IDENTIFY" -format '%[*]\n' -- "$f" > "$TMP/meta" 2> "$TMP/im_err"; then
    # Not readable as an image (broken, or not an image at all): not checked, like a binary file.
    image_not_checked "$name" "$f" "identify: $(head -1 "$TMP/im_err" | sed 's/.*: //')"; return 0
  fi
  [[ -s "$TMP/im_err" ]] && echo "data-guard.sh: identify warned on $name, so parts of it may not be read: $(head -1 "$TMP/im_err")" >&2
  # IPTC and XMP, on every image (a PNG keeps them compressed, so no marker shows they're there).
  # convert says "no 8BIM / APP1 data is available" or "no IPTC / XMP profile available" when there are
  # none; any other error means not checked.
  local absent='no (8BIM|APP1) data is available|no (IPTC|XMP) profile available'
  for coder in iptctext xmp; do
    if ! "$CONVERT" "$f[0]" "$coder:-" >> "$TMP/meta" 2> "$TMP/im_err" \
       && ! command grep -q -E "$absent" "$TMP/im_err"; then
      image_not_checked "$name" "$f" "convert $coder: $(head -1 "$TMP/im_err" | sed 's/.*: //')"; return 0
    fi
  done
  tr '\000' '\n' < "$f" | sed -n '/<x:xmpmeta/,/x:xmpmeta>/p' >> "$TMP/meta"
  find_in "$name" "$TMP/meta" | awk -F'\t' -v OFS='\t' '{ $2 = 0; print }'
}

image_not_checked() {   # image_not_checked <name> <file> <why>: an "image" find, its bytes hashed
  echo "data-guard.sh: $1 isn't checked ($3)" >&2
  printf '%s\t0\timage\t%s\n' "$1" "$(sha256sum < "$2" | cut -c1-16)"
}

is_utf16() { local bom; bom=$(head -c2 -- "$1" | od -An -tx1 | tr -d ' \n'); [[ "$bom" == fffe || "$bom" == feff ]]; }

# describe <path> <line> <kind>: how a find is shown. Never the value.
describe() {
  if [[ "$3" == binary || "$3" == image ]]; then printf '%s: %s' "$1" "${KIND_LABEL[$3]}"
  elif [[ "$2" == 0 ]]; then printf '%s: %s in the image metadata' "$1" "${KIND_LABEL[$3]}"
  else printf '%s:%s: %s' "$1" "$2" "${KIND_LABEL[$3]}"; fi
}

# normalise <kind> <raw>: prints the value in a comparable form, or fails when it's an exception.
normalise() {
  local kind=$1 raw=$2 v
  case "$kind" in
    email)
      v="${raw,,}"
      local local_part="${v%@*}" domain="${v#*@}" tld="${v##*.}"
      [[ "$FILE_TLDS" == *" $tld "* ]] && return 1
      [[ "$domain" =~ ^[0-9]+x\. ]] && return 1
      [[ "$domain" =~ (^|\.)example\.(com|org|net)$ || "$domain" == *.example || "$domain" == *.test ]] && return 1
      [[ "$domain" == bergstromdomain.com || "$domain" == *.bergstromdomain.com ]] && return 1
      [[ "$domain" == users.noreply.github.com ]] && return 1
      case "$local_part@$domain" in git@github.com|noreply@github.com|noreply@anthropic.com) return 1 ;; esac
      ;;
    phone)
      raw="${raw#"${raw%%[+0-9(]*}"}"   # drop the character matched before the number
      v="${raw//[^0-9]/}"
      if [[ "$raw" == +* ]]; then
        v="${v:2}"                       # drop the 61 or 46
        [[ "$v" == 0* ]] || v="0$v"      # "+46 (0)8 …" already has its 0
      elif [[ "$v" == 0061* || "$v" == 0046* ]]; then
        v="${v:4}"                       # drop the 0061 or 0046
        [[ "$v" == 0* ]] || v="0$v"
      fi
      local p; for p in "${FAKE_PHONE_PREFIXES[@]}"; do [[ "$v" == "$p"* ]] && return 1; done
      ;;
    name) v="${raw,,}" ;;
    binary|image) v=$raw ;;
    *) return 1 ;;
  esac
  printf '%s' "$v"
}

# keep_new <old values file> : reads finds on stdin, drops those whose kind+value the old text held.
keep_new() {
  local oldf=$1
  declare -A old=()
  local f l k v
  if [[ -s "$oldf" ]]; then
    while IFS=$'\t' read -r f l k v; do old["$k"$'\t'"$v"]=1; done < "$oldf"
  fi
  while IFS=$'\t' read -r f l k v; do
    [[ "$k" != binary && "$k" != image && -n "${old["$k"$'\t'"$v"]:-}" ]] && continue
    printf '%s\t%s\t%s\t%s\n' "$f" "$l" "$k" "$v" || return 2
  done
}

# drop_allowed : reads finds on stdin, drops those with an allow line for their path.
drop_allowed() {
  local f l k v
  while IFS=$'\t' read -r f l k v; do
    allowed_by_file "$f" "$k" "$v" && continue
    printf '%s\t%s\t%s\t%s\n' "$f" "$l" "$k" "$v" || return 2
  done
}

repo_root_for() {    # repo_root_for <path>: the git top level holding it, or fails
  local d; d=$(dirname "$1")
  while [[ ! -d "$d" ]]; do d=$(dirname "$d"); done
  git -C "$d" rev-parse --show-toplevel 2>/dev/null
}

# ── Modes ───────────────────────────────────────────────────────────────────────────────────
mode_write() {
  command -v jq >/dev/null 2>&1 || exit 0
  local input tool path cwd root rel count i offset old new prefix
  input=$(cat) || exit 0
  printf '%s' "$input" | jq -e 'type == "object"' >/dev/null 2>&1 || exit 0
  tool=$(printf '%s' "$input" | jq -r '.tool_name // empty') || exit 0
  path=$(printf '%s' "$input" | jq -r '.tool_input.file_path // .tool_input.notebook_path // empty') || exit 0
  case "$tool" in Write|Edit|MultiEdit|NotebookEdit) ;; *) exit 0 ;; esac
  [[ -n "$path" ]] || exit 0
  if [[ "$path" != /* ]]; then
    cwd=$(printf '%s' "$input" | jq -r '.cwd // empty'); path="${cwd:-$PWD}/$path"
  fi
  root=$(repo_root_for "$path") || exit 0
  rel="${path#"$root"/}"
  git -C "$root" check-ignore -q -- "$rel" 2>/dev/null && exit 0
  load_names "$root"; load_allow "$root"

  # The new text, as segments that each start at a known line of the file.
  local current=""
  [[ -f "$path" ]] && current=$(cat -- "$path" 2>/dev/null)
  : > "$TMP/segments"
  case "$tool" in
    Write)        printf '%s' "$input" | jq -j '.tool_input.content // ""' > "$TMP/seg0" || exit 0; echo 1 > "$TMP/segments" ;;
    NotebookEdit) printf '%s' "$input" | jq -j '.tool_input.new_source // ""' > "$TMP/seg0" || exit 0; echo 1 > "$TMP/segments" ;;
    Edit|MultiEdit)
      if [[ "$tool" == Edit ]]; then
        printf '%s' "$input" | jq -c '[{old_string: (.tool_input.old_string // ""), new_string: (.tool_input.new_string // "")}]' > "$TMP/edits" || exit 0
      else
        printf '%s' "$input" | jq -c '[.tool_input.edits[]? | {old_string: (.old_string // ""), new_string: (.new_string // "")}]' > "$TMP/edits" || exit 0
      fi
      count=$(jq 'length' "$TMP/edits") || exit 0
      for ((i = 0; i < count; i++)); do
        old=$(jq -j ".[$i].old_string" "$TMP/edits"; printf x); old="${old%x}"
        jq -j ".[$i].new_string" "$TMP/edits" > "$TMP/seg$i" || exit 0
        offset=1
        if [[ -n "$old" && "$current" == *"$old"* ]]; then
          prefix="${current%%"$old"*}"
          offset=$(( $(printf '%s' "$prefix" | wc -l) + 1 ))
        fi
        echo "$offset" >> "$TMP/segments"
      done
      ;;
  esac

  # Values the file already holds.
  : > "$TMP/old"
  [[ -f "$path" ]] && { find_in "$rel" "$path" > "$TMP/old" || exit 0; }

  : > "$TMP/finds"
  i=0
  while read -r offset; do
    find_in "$rel" "$TMP/seg$i" | awk -F'\t' -v OFS='\t' -v o="$offset" '{ $2 = $2 + o - 1; print }' >> "$TMP/finds" || exit 0
    i=$((i + 1))
  done < "$TMP/segments"

  keep_new "$TMP/old" < "$TMP/finds" | drop_allowed > "$TMP/new" || exit 0
  [[ -s "$TMP/new" ]] || exit 0

  local list f l k v
  list=$(sort -u -t$'\t' -k2,2n -k3,3 "$TMP/new" | while IFS=$'\t' read -r f l k v; do printf '  line %s: %s\n' "$l" "${KIND_LABEL[$k]}"; done | uniq)
  local reason="data-guard.sh (hook 8): this would add personal data to $rel, a file in the public repo:
$list
Don't write it. Use made-up data instead (an example.com address, a number from the made-up ranges in data-guard.sh, an invented organisation), or leave it out. If it truly belongs in the repo, ask Nik to add an allow line: .claude/hooks/data-guard.sh allow-entry <file> prints one. Don't repeat the value in your reply."
  jq -n --arg r "$reason" '{hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: "deny", permissionDecisionReason: $r}}'
  exit 0
}

mode_prompt() {
  command -v jq >/dev/null 2>&1 || exit 0
  local input dir root kinds count
  input=$(cat) || exit 0
  printf '%s' "$input" | jq -e 'type == "object"' >/dev/null 2>&1 || exit 0
  printf '%s' "$input" | jq -j '.prompt // ""' > "$TMP/prompt" || exit 0
  dir=$(printf '%s' "$input" | jq -r '.cwd // empty'); [[ -n "$dir" ]] || dir="${CLAUDE_PROJECT_DIR:-}"
  : > "$TMP/names_ci"; : > "$TMP/names_cs"
  if [[ -n "$dir" ]] && root=$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null); then load_names "$root"; fi
  find_in prompt "$TMP/prompt" > "$TMP/finds" || exit 0
  [[ -s "$TMP/finds" ]] || exit 0
  count=$(cut -f3,4 "$TMP/finds" | sort -u | wc -l | tr -d ' ')
  kinds=""
  local k; for k in email phone name; do
    cut -f3 "$TMP/finds" | command grep -qx "$k" && kinds+="${kinds:+, }${KIND_LABEL[$k]}"
  done
  local note="data-guard.sh (hook 8): this prompt holds personal data ($count item(s): $kinds). Use it only in this conversation: don't copy it into any file, commit message, PR text, plan or memory, and don't repeat it back. Anything that goes in the repo uses made-up data. The write hook and the pre-commit check will stop it anyway."
  jq -n --arg n "$note" '{hookSpecificOutput: {hookEventName: "UserPromptSubmit", additionalContext: $n}}'
  exit 0
}

stop_commit() {
  echo "data-guard.sh (hook 8): the check itself failed ($1), so the commit is stopped. The commit is the last stop before the public repo: fix the check, or run it by hand with .claude/hooks/data-guard.sh staged." >&2
  exit 1
}

mode_staged() {
  local root status a b
  root=$(git rev-parse --show-toplevel 2>/dev/null) || stop_commit "not in a git repo"
  cd "$root" || stop_commit "can't enter the repo"
  load_names "$root"; load_allow "$root"
  [[ -z "$NAMES_UNREADABLE" ]] || stop_commit "the name list $NAMES_REL can't be read"
  [[ -n "$NAMES_FILE" ]] || echo "data-guard.sh: no $NAMES_REL, so names aren't being checked (emails and phone numbers are)." >&2
  local has_head=1; git rev-parse -q --verify HEAD >/dev/null || has_head=0
  git diff --cached --name-status -z -M --diff-filter=ACMRT > "$TMP/staged" || stop_commit "git diff failed"
  : > "$TMP/finds"
  while IFS= read -r -d '' status; do
    IFS= read -r -d '' a || stop_commit "unexpected git diff output"
    b=$a
    [[ "$status" == R* || "$status" == C* ]] && { IFS= read -r -d '' b || stop_commit "unexpected git diff output"; }
    git show ":$b" > "$TMP/new_file" 2>/dev/null || stop_commit "can't read the staged $b"
    : > "$TMP/old_file"
    (( has_head )) && git show "HEAD:$a" > "$TMP/old_file" 2>/dev/null
    find_any "$b" "$TMP/old_file" > "$TMP/old" || stop_commit "grep failed on $a (see grep's message above)"
    find_any "$b" "$TMP/new_file" > "$TMP/new_finds" || stop_commit "grep failed on $b (see grep's message above)"
    keep_new "$TMP/old" < "$TMP/new_finds" >> "$TMP/finds" || stop_commit "comparing with HEAD failed"
  done < "$TMP/staged"
  drop_allowed < "$TMP/finds" > "$TMP/new" || stop_commit "allow check failed"
  [[ -s "$TMP/new" ]] || exit 0
  {
    echo "data-guard.sh (hook 8): commit stopped. The staged changes add personal data:"
    local f l k v
    while IFS=$'\t' read -r f l k v; do printf '  %s\n' "$(describe "$f" "$l" "$k")"; done < "$TMP/new" | uniq
    echo "Replace it with made-up data or take it out (a binary file can't be checked: commit a text form, or add an allow line). A real exception needs an allow line with a reason in $ALLOW_REL (data-guard.sh allow-entry <file> prints one)."
  } >&2
  exit 1
}

scan_failed() { echo "data-guard.sh: the check itself failed (see grep's message above), so nothing is reported clean." >&2; exit 2; }

mode_scan() {
  local root
  root=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "data-guard.sh: not in a git repo" >&2; exit 2; }
  load_names "$root"; load_allow "$root"
  [[ -z "$NAMES_UNREADABLE" ]] || { echo "data-guard.sh: the name list $NAMES_REL can't be read" >&2; exit 2; }
  [[ -n "$NAMES_FILE" ]] || echo "data-guard.sh: no $NAMES_REL, so names aren't being checked." >&2
  if [[ $# -gt 0 ]]; then
    : > "$TMP/files"
    local arg rel n
    for arg in "$@"; do
      if [[ -f "$arg" ]]; then
        rel=$(realpath -s --relative-to="$root" -- "$arg") || { echo "data-guard.sh: can't place $arg in the repo" >&2; exit 2; }
        printf '%s\0' "$rel" >> "$TMP/files"
      elif [[ -d "$arg" ]]; then
        git ls-files -z --full-name -- "$arg" > "$TMP/dir" || { echo "data-guard.sh: git ls-files failed" >&2; exit 2; }
        n=$(tr -cd '\0' < "$TMP/dir" | wc -c)
        (( n > 0 )) || { echo "data-guard.sh: no tracked files in $arg, so nothing was checked" >&2; exit 2; }
        cat "$TMP/dir" >> "$TMP/files"
      else echo "data-guard.sh: not found: $arg" >&2; exit 2; fi
    done
    cd "$root" || exit 2
  else
    (cd "$root" && git ls-files -z) > "$TMP/files" || { echo "data-guard.sh: git ls-files failed" >&2; exit 2; }
    cd "$root" || exit 2
  fi
  : > "$TMP/all"
  # find_in in batches so a big repo doesn't overflow the argument list
  local batch=() f missing=0
  while IFS= read -r -d '' f; do
    [[ -f "$f" ]] || { missing=$((missing + 1)); continue; }
    batch+=("$f")
    if (( ${#batch[@]} >= 400 )); then find_any - "${batch[@]}" >> "$TMP/all" || scan_failed; batch=(); fi
  done < "$TMP/files"
  if (( ${#batch[@]} )); then find_any - "${batch[@]}" >> "$TMP/all" || scan_failed; fi
  drop_allowed < "$TMP/all" > "$TMP/new" || exit 2
  local n; n=$(wc -l < "$TMP/new" | tr -d ' ')
  (( missing == 0 )) || echo "data-guard.sh: $missing tracked file(s) missing from the working tree, not checked." >&2
  if (( n == 0 )); then
    (( missing == 0 )) || exit 2
    echo "data-guard.sh: no personal data found."; exit 0
  fi
  local l k v
  while IFS=$'\t' read -r f l k v; do printf '%s\n' "$(describe "$f" "$l" "$k")"; done < "$TMP/new" | uniq
  echo "data-guard.sh: $n find(s)." >&2
  exit 1
}

mode_allow_entry() {
  local file=${1:-} root rel
  [[ -f "$file" ]] || { echo "usage: data-guard.sh allow-entry <file>" >&2; exit 2; }
  root=$(repo_root_for "$(cd "$(dirname "$file")" && pwd)/$(basename "$file")") || { echo "data-guard.sh: not in a git repo" >&2; exit 2; }
  rel="$(cd "$(dirname "$file")" && pwd)/$(basename "$file")"; rel="${rel#"$root"/}"
  load_names "$root"
  local f l k v
  find_any "$rel" "$file" > "$TMP/entry" || { echo "data-guard.sh: the check itself failed on $file" >&2; exit 2; }
  [[ -s "$TMP/entry" ]] && echo "# Allow lines are for made-up values only: the hash can be reversed for a phone number, so an allow line for a real value would publish it. Replace a real value instead."
  while IFS=$'\t' read -r f l k v; do
    printf '# %s\n%s\t%s\t%s\tREASON?\n' "$(describe "$rel" "$l" "$k")" "$rel" "$k" "$(value_hash "$k" "$v")"
  done < "$TMP/entry"
}

case "$MODE" in
  write)       mode_write ;;
  prompt)      mode_prompt ;;
  staged)      mode_staged ;;
  scan)        mode_scan "$@" ;;
  allow-entry) mode_allow_entry "$@" ;;
  *) echo "usage: data-guard.sh write|prompt|staged|scan [path…]|allow-entry <file>" >&2; exit 2 ;;
esac
