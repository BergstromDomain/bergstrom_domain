# CHANGE

* Title: Core Snags group 11: the data guard (hook 8) keeps checking when part of it can't run, reads image metadata, and its known gaps are pinned by tests
* App: Claude
* Source: Review: silent-failure-hunter and pr-test-analyzer, feature/claude-data-guard (Step 3i PR A, PR #191), Snags #136–#144
* Changes: Step 3i PR A (PR #191): `.claude/hooks/data-guard.sh`, `.claude/hooks/tests/data-guard.test.sh`, `.githooks/pre-commit`, `.claude/hooks/protect-files.sh`, `.claude/hookify.block-protected-files-shell-write.local.md`
* Size: Medium: one PR
* Status: Done
* Done in: PR #224

**Done 2026-12-27 (PR #224).** Built as planned, plus two review rounds (every image read, IPTC/XMP always, protect-files resolves paths). Follow-ups: Snags #179–#182.

A blank `A:` line means "take the default". Nik's name list (`docs/private/data-guard-names.txt`) is
never read or written for this work: every test uses a made-up list in a throwaway repo.

---

## Today
* **#136:** `find_in` (`.claude/hooks/data-guard.sh:156-177`) runs four greps; the phone one needs
  `grep -P`. Without PCRE it fails, `rc=2`, and the whole find fails. The commit check and scan then
  stop (fail closed, right), but the **write hook** fails open (`:317`, `:322` → `exit 0`), so emails
  and names stop being checked on writes too, and nothing says so.
* **#137:** `find_any` (`:199-200`) lets images and fonts through unread. 14 of the 319 tracked images
  carry EXIF, XMP or PNG text chunks, which can hold a name or a place.
* **#138:** `find_in` turns grep's NUL after the file name into a tab and splits on tabs (`:160-171`), so
  a tracked path holding a tab would lose its finds in a scan. No such path exists.
* **#139:** an allow line holds 16 hex characters of an unkeyed sha256 (`value_hash`, `:143`); for a
  phone number that can be reversed in seconds, so an allow line for a **real** value would publish it.
  Allow lines are meant for made-up values.
* **#140:** known pattern misses: `0061` / `0046` prefixes, `+61 (0)4…`, dotted groups (`04xx.xxx.xxx`),
  a Swedish landline with spaces only after the area code (`08 xxx xx xx`), `sms:` / `callto:` links,
  addresses at ccTLDs that are also on `FILE_TLDS` (`.py`, `.md`, `.sh`, `.ts`), a listed two-word name
  split over a line break. Known false alarm: a zero-padded 10-digit ID starting 02/03/04/07/08.
* **#141, #142, #143, #144:** test gaps: edits forming a value across their boundary, staged content read
  from the index, the first commit, `old_string` not found, the pre-commit wrapper with the script missing
  (#141); the protect-files and hookify deny lines for hook 8's two files are checked only by hand (#142);
  the tests' leak check compares exact strings (#143); case 40 scans with whatever name list the machine
  has (#144).

## Wanted
* A missing PCRE turns off only the phone check, says so at session start, and the commit check and
  scan still fail closed.
* Image metadata is checked (Q-B1).
* Paths are parsed on NUL; nothing silently dropped.
* Allow lines: see Q-B2.
* The cheap pattern misses fixed, the rest pinned as known by tests (Q-B3).
* The test gaps closed; protect-files and the hookify rule get a test file on the `block-kamal.test.py`
  model; case 40 scans copies of the two files in a throwaway repo with a made-up list.

* **Build notes (after the gate):** `identify -format '%[*]'` gives PNG text chunks, JPEG comments and
  EXIF properties; the XMP packet is plain text inside the file and is read directly. GitHub's
  `ubuntu-latest` may not ship ImageMagick, so the CI `data_guard` job installs it (`apt-get install
  imagemagick`). Fonts stay unread (vendor files whose name tables hold the foundry's own contacts);
  the header says so.
* **Review round 1 (2026-12-27):** silent-failure-hunter found the image check only read images whose
  bytes held certain markers, so GIF comments, JPEG IPTC and WebP EXIF passed unread. Now every image is
  read (all frames, plus IPTC and XMP via convert); an image ImageMagick can't read, or any image without
  ImageMagick, is "not checked"; fonts pass only with a real font signature; binary paths are read
  NUL-separated. That made `spec/fixtures/files/test_image.webp` (a 45-byte stub) unreadable, so it was
  replaced with a real 1×1 WebP. pr-test-analyzer found protect-files.sh let other spellings of a
  protected path through (`docs//private/…`, `a/../`): it now also checks the resolved path.
* **Review round 2 (2026-12-27):** IPTC kept compressed in a PNG was missed and a failing `convert` was
  silent: IPTC and XMP are now read on every image, and any `convert` error other than "none there" makes
  the image not checked. Known limit, Snag #182: only what ImageMagick decodes is read. Nik ran two test
  edits himself, since the hookify rules on hook 8's files and on hard resets block them for Claude.

## Why
* A guard that switches itself off without a word is worse than none: it looks on.

## What it touches
* Code: `.claude/hooks/data-guard.sh`, `.claude/hooks/session-context.sh` (the PCRE line).
* Specs: `.claude/hooks/tests/data-guard.test.sh` (new cases; case 40 changes on purpose), new
  `.claude/hooks/tests/protect-files.test.sh` (protect-files.sh and the hookify rule's hook 8 lines).
* Permissions: none (no persona, no app code).
* User Guide: none. `docs/Claude_Tooling_Summary.md` if it describes images passing unread.
* Data: none. GitHub CI's `data-guard.sh scan` runs the new rules: the branch must scan clean.

## PERMISSIONS
No persona's access changes (Claude tooling only).

## Test cases
See `# TEST DESIGN / ## Group 11` in `BergstromDomain_Core_Snags_Plan.md` (after the gate).

## Open questions

### ⭐ Q-B1 Images (#137)
* **Option A:** read each image's metadata (EXIF, XMP, PNG text) with ImageMagick's `identify` and check
  it like text; a find is reported like any other. Where `identify` is missing, the commit check and scan
  report the image as "not checked" (fail closed), the write hook doesn't apply (images aren't written
  with Edit/Write).
* **Option B:** don't read them; scan and the commit check print "N images not checked" so it's visible.
* **Option C:** read the whole image as text. Today that flags 23 images for an email-like string and 7
  for a phone-like one, mostly random bytes: each would need an allow line.
* **Default:** Option A: the metadata is where a name or place would be, and it reads 14 images, not 319.

A: Option A (Nik, 2026-12-27: "Yes to all defaults")

### Q-B2 Allow lines for real values (#139)
* **Option A:** keep the plain hash; say in the header and in `allow-entry`'s output that allow lines are
  for made-up values only, since the hash can be reversed.
* **Option B:** a keyed hash (HMAC) with the key in git-ignored `docs/private/`. Then allow lines only
  work where the key is (not in GitHub CI, not on another machine), and Nik has a key to keep.
* **Default:** Option A: no real value should be in the repo at all, and CI must be able to check allow lines.

A: Option A (Nik, 2026-12-27)

### Q-B3 Pattern misses (#140)
* **Option A:** fix the cheap ones: `0061` / `0046`, `+61 (0)4`, dotted groups, a Swedish landline with spaces only after the area code, `sms:` and
  `callto:`. Pin the rest as known in a "known misses" block (ccTLD vs file extension, a name over a line
  break, the 10-digit ID false alarm), so a later change shows up.
* **Option B:** pin everything as today and fix nothing.
* **Default:** Option A: each fix is one alternative in a regex, and the scan of the repo must stay clean
  (checked before commit).

A: Option A (Nik, 2026-12-27)
