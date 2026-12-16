# reference:load rehearsal, 2026-12-16

A rehearsal of the PROD reference-data load (step 3h), run with the data-import skill
(`.claude/skills/data-import/`) on a fresh database. Public reference data only; the admin is a
made-up rehearsal user.

| | |
|---|---|
| Source | `docs/reference-data/` at git HEAD (11 CSVs, 108 rows, 11 logos), copied to `tmp/imports/reference-load-2026-12-16/source/`. The local uncommitted edit to `blog_categories.csv` was not used. |
| Target | `bergstromdomain_rehearsal`, created with `db:create db:schema:load` (no seeds) via `DATABASE_URL` |
| Run as | `rehearsal-admin@example.com` (admin, active), created in the rehearsal database only |
| Tool | `DIR=<work>/source OUT=<work>/log.json bin/rails 'reference:load[<app>,rehearsal-admin@example.com]'`, one app at a time |
| Backup | `tmp/backups/bergstromdomain_rehearsal-20261215T194610Z.dump` (pg_dump -Fc, checked with pg_restore --list) |
| Restore | `pg_restore --clean --if-exists -h localhost -U bergstrom -d bergstromdomain_rehearsal tmp/backups/bergstromdomain_rehearsal-20261215T194610Z.dump` (not needed) |
| Approval | Nik: "OK, apply all four to the rehearsal database", given after the four pre-apply reports |

## Result

| App | Rows | Create | Skip | Refuse | Records logged | Pre check | Post check | Apply took |
|---|---|---|---|---|---|---|---|---|
| chronicle | 25 | 25 | 0 | 0 | 25 | GO, BLOCKING none | CONTINUE, BLOCKING none | 1.7 s |
| cookbook | 37 | 37 | 0 | 0 | 37 | GO, BLOCKING none | CONTINUE, BLOCKING none | 2.0 s |
| dossier | 28 | 28 | 0 | 0 | 28 | GO, BLOCKING none | CONTINUE, BLOCKING none | 1.8 s |
| occasions | 18 | 18 | 0 | 0 | 18 + 11 logo attachments | GO, BLOCKING none | CONTINUE, BLOCKING none | 2.0 s |
| **Total** | **108** | **108** | **0** | **0** | **108 + 11** | | | **7.5 s** |

- **Re-run:** a second dry run of all four apps planned 108 `skip_exists`, 0 creates, no drift (1.5 s).
- **Time:** 8 min 13 s from creating the database to the re-run (19:45:39Z–19:53:52Z), of which about
  2 min was waiting for the OK and about 4 min the verifier's four post checks. Applying took 7.5 s.
- **Side tables:** 108 friendly_id slug rows and 11 Active Storage attachments and blobs, each owned
  by a logged record; every blob's checksum matches its source logo.

## Findings (all LISTED, none BLOCKING)

1. **IDs don't start at 1** in an empty table (blog_categories starts at 26): the dry run used up the
   sequence values, which a rollback doesn't return. Expected; logged and database IDs agree.
2. **The log named the import `reference-load`**, the manifest `reference-load-2026-12-16`. Fixed after
   the rehearsal: `ReferenceDataLoader.write` now takes the name from the `manifest.json` beside its output.
3. **Plan rows carry a `table` field** that the skill's `formats.md` didn't define; correct on every row.
4. Yes/No cells saved as booleans, Sort Order as an integer, blank cells as nil: all match the source.
5. **Logo files go to the development `storage/` folder**: `DATABASE_URL` changes the database, not
   Active Storage's disk, so the rehearsal's 11 blobs sit beside development's. Harmless (unique keys);
   they become orphans when the rehearsal database is dropped.

## For the PROD run (step 3h)

Same commands without `DATABASE_URL`, run by Nik: back up with the PROD backup method (still to be
decided in deploy-readiness), `DRY_RUN=1 ... reference:load[all,ADMIN_EMAIL]`, the verifier's pre check,
then each app with its own OK and post check. Expect 108 creates on an empty PROD database; any skip
or drift there means data already exists and needs a look before applying.

**Before the PROD run:** fix the two HIGH findings below (F1, F2). They decide whether the log and
the error message can be trusted when something goes wrong after a commit, which is the case a PROD
run most needs to report correctly.

## Follow-ups (review findings not fixed)

Found by the ship-block reviewers (2026-12-16) on PR #163 (data-import skill) and PR B
(`reference:load`). None blocked the push; each is a to-do for a later `Main:` or `Claude:` fix.
Line numbers are as of commit 37b7bd0.

| ID | Severity | Where | Finding | Suggested fix |
|---|---|---|---|---|
| F1 | HIGH | `app/services/reference_data_loader.rb:206` | `rescue StandardError` also covers the commit and `after_commit` (logo uploads), so an error there says "nothing saved" while rows were committed, and the block is left out of the log | Rescue only inside the transaction; after the commit, re-raise with "saved, but …" and keep the block in the result |
| F2 | HIGH | `app/services/reference_data_loader.rb:121`, `:133` | A malformed `manifest.json`, `log.json` or `approvals.json` makes `write` raise after the commit, so `log.json` isn't written | Read and parse the work-folder JSON before `run!`, and refuse to start if it doesn't parse |
| F3 | MEDIUM | `app/services/reference_data_loader.rb:207` | The re-raised `Error` drops the original backtrace | Pass `cause` through (or keep `e.backtrace`) and print it in the rake task |
| F4 | MEDIUM | `lib/tasks/reference.rake:17` | After a failed dry run, the abort message says blocks were "saved" | Say "planned" when `DRY_RUN` is set |
| F5 | MEDIUM | `app/services/reference_data_loader.rb:125` | An approval without a database matches any database, and the latest approval is used, while preflight needs the database and takes the first | Use one rule in both: the database must match; pick the latest |
| F6 | MEDIUM | `.claude/skills/data-import/scripts/preflight.rb:40` | Any line reading "BLOCKING: none" passes, not only the report's header line | Match the first `BLOCKING:` line only |
| F7 | MEDIUM | `.claude/skills/data-import/scripts/preflight.rb:55` | plan.json's `database` isn't compared with the target database | Refuse when it differs |
| F8 | MEDIUM | `.claude/skills/data-import/scripts/preflight.rb:46`, `:52` | An unreadable `made_at` is reported as "older than 12 hours" | Report "made_at can't be read" separately |
| F9 | MEDIUM | `.claude/skills/data-import/scripts/db_state.rb:49`, `:75` | A table that crosses `ROW_LIMIT` (5000) between snapshot and diff shows every row as changed | Compare digests on both sides when either side is digest-only |
| T1 | 7 | `spec/services/reference_data_loader_spec.rb` | Choosing the approval by database isn't specced (pairs with F5) | Spec two approvals for different databases |
| T2 | 6 | `reference_data_loader.rb` `log_for` | A second real run of the same block replaces its log entry, and the backup fallback isn't specced (preflight refuses an applied block, so it needs a deliberate override) | Spec it, and decide whether to append instead |
| T3 | 5 | spec | No case-insensitive match with Swedish letters (Göteborg / GÖTEBORG) against `LOWER()` | Add an Edge Case |
| T4 | 4 | `reference_data_loader.rb` `decide` | Two rows with a blank name: the second is refused as "Duplicate" instead of "Name can't be blank" | Skip the duplicate check for blank keys |
| T5 | 3 | spec | Reordered CSV columns, an email with spaces or capitals, and the rake task's partial-log path aren't specced | Add specs |
| T6 | — | spec W2, W1 | The re-run log example could also check the database; the unreadable/missing example could be split in two | Tidy when touching the spec |

Kept on purpose: H2 hard-codes the committed row counts (108 and per file), as the PROD checklist,
so a CSV change has to update it.

## Verifier reports (verbatim)

### import-verifier: reference-load-2026-12-16 / block chronicle / pre

BLOCKING: none

LISTED: 2
- [L1] chronicle/blog_categories.csv: note: the source matches git HEAD (sha256 9cdff56e…). The working-tree docs/reference-data/chronicle/blog_categories.csv differs (0e102d51…, an uncommitted edit). This agrees with the manifest note: that edit is not part of this import.
- [L2] chronicle/blog_categories.csv:2-26: note: every plan row has an extra `table` field that formats.md doesn't define. It is correct for every row (blog_categories), so it does no harm.

Checked:
- Files: 1 (SHA-256 match, bytes match, UTF-8, no BOM, LF, header matches); source rows 25; manifest rows 25; plan rows 25
- Decisions: create 25, skip_exists 0, update 0, soft_delete 0, refuse 0
- Keys and attrs equal the source cells exactly for all 25 rows. No duplicate keys. Rows are in source order. Marks: none, and no update or soft_delete in the plan.
- Database (bergstromdomain_rehearsal, read through db_state.rb rows): blog_categories has 0 rows, so no create conflicts. The development database has 25 rows, which confirms DATABASE_URL pointed at rehearsal.
- Not checked: nothing

Verdict: GO


### import-verifier: reference-load-2026-12-16 / block cookbook / pre

BLOCKING: none

LISTED: 1
- [L1] cookbook/*.csv: note: plan rows carry an extra `table` field that formats.md doesn't define. It is correct for all 37 rows.

Checked:
- Files: 3 (SHA-256 match, bytes match, UTF-8, no BOM, LF, headers match); source rows 37 (cuisines 18, food_types 14, languages 5); manifest rows 37 (18/14/5); plan rows 37 (18/14/5)
- Decisions: create 37, skip_exists 0, update 0, soft_delete 0, refuse 0
- Keys and attrs equal the source cells exactly, including the flag emoji byte for byte and the quoted descriptions that contain commas. No duplicate keys within a table. Rows are in source order. Marks: none.
- Database: cuisines, food_types and languages each have 0 rows. No create conflicts.
- Not checked: nothing

Verdict: GO


### import-verifier: reference-load-2026-12-16 / block dossier / pre

BLOCKING: none

LISTED: 2
- [L1] dossier/credential_types.csv:2-7, dossier/employment_types.csv:2-7: note: the plan casts some cells to typed values: "Yes"/"No" become true/false (training, permanent, personal, career_break) and "1"–"6" become integers (position). Every cast matches its source cell.
- [L2] dossier/*.csv: note: empty Description cells are planned as description: nil (credential_types 2-7, employment_types 2-5, industries 2-5, locations 2-4, roles 2-10). This matches the empty source cells. Extra `table` field on every plan row, all correct.

Checked:
- Files: 5 (SHA-256 match, bytes match, UTF-8, no BOM, LF, headers match); source rows 28 (credential_types 6, employment_types 6, industries 4, locations 3, roles 9); manifest rows 28; plan rows 28
- Decisions: create 28, skip_exists 0, update 0, soft_delete 0, refuse 0
- Keys and attrs match the source cells under the manifest column mapping. The Locations key is "City, Country", per the manifest key [city, country]. No duplicate keys. Rows are in source order. Marks: none.
- Database: the 5 dossier_* tables each have 0 rows. No create conflicts.
- Not checked: nothing

Verdict: GO


### import-verifier: reference-load-2026-12-16 / block occasions / pre

BLOCKING: none

LISTED: 2
- [L1] occasions/social_media_platforms.csv:2-12: note: the manifest maps "Logo Filename" to `logo`, which is an Active Storage attachment, not a column. The plan carries the filename as attrs.logo. All 11 filenames exist in source/occasions/logos/ and are listed in manifest `logos`. All 11 logo files match the manifest's sha256 and bytes. No logo file is left unused.
- [L2] occasions/*.csv: note: plan rows carry an extra `table` field that formats.md doesn't define. It is correct for all 18 rows.

Checked:
- Files: 2 CSV (SHA-256 match, bytes match, UTF-8, no BOM, LF, headers match) + 11 logos (SHA-256 match); source rows 18 (event_types 7, social_media_platforms 11); manifest rows 18; plan rows 18
- Decisions: create 18, skip_exists 0, update 0, soft_delete 0, refuse 0
- Keys and attrs equal the source cells exactly. No duplicate keys. Rows are in source order. Marks: none.
- Database: event_types, social_media_platforms, active_storage_attachments and friendly_id_slugs each have 0 rows. No create conflicts. The rehearsal admin user (rehearsal-admin@example.com) exists, with role admin and status active.
- Not checked: nothing

Verdict: GO

### import-verifier: reference-load-2026-12-16 / block chronicle / post

BLOCKING: none

LISTED: 2
- [L1] log.json: note: the top-level `"import"` is `"reference-load"`, but manifest.json and plan.json say `"reference-load-2026-12-16"`. This is a naming mismatch only. The database, backup and restore paths match backup.json.
- [L2] blog_categories / friendly_id_slugs: note: new IDs start at 26 (blog_categories) and 109 (friendly_id_slugs), although the snapshot had 0 rows in each table. The caller says the dry run used up those sequence values. The logged IDs and the database IDs are the same (26–50).

Checked:
- Files: 1 (SHA-256 match, 9cdff56e…aabb8, 1319 bytes, LF, no BOM, ASCII); source rows 25; manifest rows 25; plan rows 25 (chronicle)
- Decisions: create 25, skip_exists 0, update 0, soft_delete 0, refuse 0 (plan). Log has 25 creates, 0 skipped, 0 refused. Manifest has no marks.
- Database (post only): created 25, changed 0, deleted 0 in blog_categories (IDs 26–50). Each one matches a log record by ID. The logged name, icon and description equal both the database value and the source cell for lines 2–26 exactly, with no changes needed. Side tables: 25 new rows. All 25 are friendly_id_slugs (IDs 109–133), each with sluggable_type BlogCategory, a sluggable_id from the logged records, and a slug equal to that record's slug. active_storage_attachments and active_storage_blobs: 0 new, 0 changed, 0 deleted. No hard deletes in any table in the snapshot.
- Not checked: nothing

Verdict: CONTINUE

### import-verifier: reference-load-2026-12-16 / block cookbook / post

BLOCKING: none

LISTED: 2
- [L1] log.json: note: the top-level `"import"` is `"reference-load"` (the same in plan.json), but manifest.json says `"reference-load-2026-12-16"`. This was already listed for chronicle. It is a naming mismatch only: the log's database, backup and restore match backup.json.
- [L2] cuisines / food_types / languages / friendly_id_slugs: note: new IDs start at 19 (cuisines), 15 (food_types), 6 (languages) and 134 (friendly_id_slugs), although the snapshot had 0 rows in each model table. You said the dry run used up these sequence values (already listed for chronicle). The logged IDs and the database IDs are the same.

Checked:
- Files: 3 (SHA-256 match, bytes match 723/665/113; UTF-8, no BOM, no CR; headers match the manifest); source rows 37 (cuisines 18, food_types 14, languages 5); manifest rows 37 (18/14/5); plan rows 37 (18/14/5); log records 37 (18/14/5)
- Decisions: create 37, skip_exists 0, update 0, soft_delete 0, refuse 0 (plan). The log has 37 `op: create`, 0 skipped, 0 refused, 0 warnings. The manifest has no marks.
- Database (post only): created 37, changed 0, deleted 0 in cuisines (IDs 19–36), food_types (IDs 15–28) and languages (IDs 6–10). Each source line has exactly one plan row and one log record. Each log ID is exactly one created row. For every row, name/flag/description, name/icon/description or name/code/flag equal the source cell, the plan attrs, the log attrs and the database value exactly, emoji flags byte for byte. The only other columns are id, slug and timestamps. No created row is missing from the log. Side tables: 37 new friendly_id_slugs rows (IDs 134–170). Each has sluggable_type Cuisine, FoodType or Language, a sluggable_id from the logged records, and a slug equal to that record's slug. friendly_id_slugs had 0 changed and 0 deleted rows. active_storage_attachments and active_storage_blobs: 0 new, 0 changed, 0 deleted. No hard deletes in any of the 6 snapshotted tables. The snapshot is from bergstromdomain_rehearsal, taken 19:50:52Z, after chronicle (it includes chronicle's slugs 109–133) and before the cookbook apply at 19:50:55Z.
- Not checked: nothing

Verdict: CONTINUE

### import-verifier: reference-load-2026-12-16 / block dossier / post

BLOCKING: none

LISTED: 2
- [L1] dossier/credential_types.csv:2-7, dossier/employment_types.csv:2-7: note: "Yes"/"No" cells are saved as booleans (training, permanent, personal, career_break), and Sort Order is saved as the integer position. Every logged value and every database value matches its source cell.
- [L2] dossier/*.csv: note: the empty Description cells are saved as nil (credential_types 2-7, employment_types 2-5, industries 2-5, locations 2-4, roles 2-10). This matches the source. The ID offset and the "reference-load" import name in log.json and plan.json are known and already listed, so they are not repeated here.

Checked:
- Files: 5 (SHA-256 match); source rows 28; manifest rows 28; plan rows 28
- Decisions: create 28, skip_exists 0, update 0, soft_delete 0, refuse 0. In the log: 28 records, all `op: create`. skipped 0, refused 0, warnings 0.
- Database (post only): created 28, changed 0, deleted 0 in dossier_credential_types (6, ids 7-12), dossier_employment_types (6, ids 7-12), dossier_industries (4, ids 5-8), dossier_locations (3, ids 4-6) and dossier_roles (9, ids 10-18). Every created row is a logged record, and every logged attribute equals both the database value and the source cell. Side tables: 28 new rows. All are in friendly_id_slugs (ids 171-198), and each belongs to a logged record by sluggable_type and sluggable_id. active_storage_attachments and active_storage_blobs: 0 created, 0 changed, 0 deleted. Hard deletes in any snapshotted table: none.
- The snapshot and the diff are both from bergstromdomain_rehearsal. The snapshot was taken at 2026-12-15T19:52:00Z, and the block was applied at 19:52:03Z.
- Not checked: nothing

Verdict: CONTINUE

### import-verifier: reference-load-2026-12-16 / block occasions / post

BLOCKING: none

LISTED: 3
- [L1] occasions/social_media_platforms.csv:2-12: note: the log's `create` attrs leave out `logo`, which the plan's attrs had. Each logo is logged instead as a separate `op: attach` record (name `logo`, filename). All 11 filenames equal the source "Logo Filename" cells.
- [L2] occasions/*: note: IDs start at event_types 8 and social_media_platforms 12 even though both tables were empty before the block. This is the known ID offset from the dry run's rolled-back sequences, so it is not a new finding.
- [L3] log.json: note: `import` is "reference-load", not the manifest's "reference-load-2026-12-16". Already known and listed.

Checked:
- Files: 2 CSV + 11 logos (SHA-256 match for all 13; the logo byte sizes also match the manifest); source rows 18 (event_types 7, social_media_platforms 11); manifest rows 18; plan rows 18
- Decisions: create 18, skip_exists 0, update 0, soft_delete 0, refuse 0. The log has 18 create, 11 attach, 0 update, 0 soft_delete, 0 skipped and 0 refused.
- Snapshot: snapshot-before-occasions.json is from database bergstromdomain_rehearsal, taken at 19:52:49Z, before applied_at 19:52:52Z. I ran the diff once against the same database.
- Database (post only): created 18 (event_types 7, IDs 8-14; social_media_platforms 11, IDs 12-22), changed 0, deleted 0 in event_types, social_media_platforms. Every row's ID matches a log record, and its name, icon, description and url equal both the log and the source cells exactly (no whitespace or encoding differences).
- Side tables: 40 new rows, 0 changed, 0 deleted:
  - friendly_id_slugs: 18 new rows, each with a sluggable_type/sluggable_id that is a logged create.
  - active_storage_attachments: 11 new rows, all name `logo`, record_type SocialMediaPlatform, record_id 12-22. Each one matches a logged attach.
  - active_storage_blobs: 11 new rows, each used by one of those attachments. Each blob's filename matches its record's logged filename (e.g. attachment 20 → record 20 The Crag → blob 20 theCrag_Logo.png).
- Blob checksums: each blob's checksum equals the base64 MD5 of its source logo file (computed read-only with Ruby Digest::MD5), and byte_size equals the source size, for all 11. The stored files under storage/<k0k1>/<k2k3>/<key> also hash to the same MD5 for all 11.
- Hard deletes: none in any of the 5 snapshotted tables.
- Not checked: tables outside the snapshot (only event_types, social_media_platforms, friendly_id_slugs, active_storage_attachments and active_storage_blobs were snapshotted). There were no skips, so there was nothing to re-check for drift.

Verdict: CONTINUE

