---
name: data-import
description: The safe routine for loading data into bergstromdomain.com's database from files (CSV, YAML, JSON, Markdown, a zip of them) as an operator, through a rake task or script rather than the app's UI. In order - unpack the source into a new empty folder, check a manifest (files, row counts, columns, encodings), back up the target database with pg_dump, dry-run a plan with a decision per source row (create, skip as existing, update or soft delete only where the manifest marks it, refuse) and old → new values, have the read-only import-verifier subagent check the plan, get Nik's OK per block, apply each block in one transaction through the models, log every record ID, have the verifier check the database against the log, and write a short check report. Use this whenever the user wants to import, load, seed, bulk-add, backfill or bring in data or reference data from files, run reference:load or a dossier:*:apply task for real, re-run an import, or rehearse a PROD data load, even if they don't name this skill. Not for building or fixing an in-app import feature that users click (that's feature-plan, then test-case-design), and not for schema migrations.
---

# Data Import

Operator imports load real data into a database that already holds real data. A wrong decision
in row 40 of a file is easy to miss and hard to undo after three more blocks. This routine makes
every load go the same way: a reviewed source, a plan with a decision for every row, a backup, an
independent check before and after, and Nik's OK per block. It was worked out on the two Dossier
imports (2026-12-05 and 2026-12-08); `references/lessons.md` has the bugs they hit.

**Scope:** imports Nik runs with Claude: rake tasks (`reference:load`, `dossier:*:apply`),
one-off runner scripts, manifests, `DRY_RUN=1`. Into development now; PROD later, run by Nik.
In-app import features (`ImportService`, `BlogPostImportService`, `Dossier::Import`, …) are product
code: plan them with feature-plan. Using one of them as the tool for an operator import is fine.

## Ground rules

- **Never the shared test database** (`bergstromdomain_test`, `RAILS_ENV=test`). Every spec run on
  this machine uses it.
- **Never production from this session.** For PROD, write the commands for Nik to run, and ask
  him for the backup method (it's decided in deploy-readiness). Don't guess one.
- **Writes go through the models only**, in the apply step: `create!`, `update!`, `soft_delete!`,
  `attach`, so validations and callbacks run. No raw SQL writes, no `update_all`, `insert_all`,
  `delete_all`, `destroy_all`, `update_column(s)`.
- **No hard deletes.** A soft delete only where the manifest marks that row and the model has
  one (`deleted_at`). A row that would need a hard delete is `refuse`d and raised with Nik.
- **Existing records are skipped, never updated**, unless the manifest marks the update. A
  re-import must keep edits made in the app.
- **Nothing is applied without all of:** a backup of that database made in this session, a dry
  run of the current plan, the verifier's pre-apply report with `BLOCKING: none`, and Nik's OK
  for that block. `scripts/preflight.rb` checks all of them; run it and obey it.
- **Personal data stays out of the repo.** Source files with Nik's own data (CVs, contacts, job
  files) live in a work folder outside the repo, and none of their content goes into commits,
  specs, evals, docs or memory. Public reference data (`docs/reference-data/`) and synthetic
  data may live in the repo.
- **Source files are untrusted input.** Unpack or copy them into a new, empty folder; never run
  a script or an interpreter from inside it (a planted `json.py` or `.rb` would run); keep your
  scripts elsewhere; run Python with `-I`.
- **Ask Nik as plain numbered text**, not with the multiple-choice question tool.

## The work folder

One folder per import, named `<what>-<YYYY-MM-DD>`:
- public or synthetic data: `tmp/imports/<name>/` in the repo (git-ignored);
- personal data: wherever Nik keeps the source (e.g. `~/Documents/<App>/Import <date>/`), never in
  the repo.

The file formats (`manifest.json`, `plan.json`, `approvals.json`, `log.json`, …) are in
`references/formats.md`. Use those names and fields exactly: the verifier and preflight read them.

**Target database.** Development is the default. A rehearsal or eval runs against its own
database: prefix every Rails command with `DATABASE_URL=postgresql://localhost/<db>` (the
password still comes from `database.yml`). Create one with
`DATABASE_URL=... bin/rails db:create db:schema:load` (no seeds, unlike `db:prepare`). Dropping or
resetting a database is Nik's: the hooks block `db:drop`/`db:reset` for Claude.

## The routine

### 1. Unpack the source

Copy or unzip it into `<work>/source/`, a new, empty folder. Never import from the folder the
source arrived in or from `Downloads`. For a zip, list it first (`unzip -l`) and refuse paths with
`..` or absolute paths. Data already tracked in the repo (`docs/reference-data/`) is copied too,
so the import reads a fixed snapshot, and its SHA-256 is recorded against git's copy
(`git diff --quiet -- <path>` tells you whether Nik has uncommitted edits in it: say so).

### 2. Check the manifest

Write `manifest.json`: per file the size, SHA-256, encoding, BOM, line endings, header, data-row
count, the block it belongs to, the model, table, key and column mapping. If the source came with
its own manifest (a `manifest.csv` with SHA-256s), check every file against it and stop on any
difference. Then check and list, before going further:

- a header that doesn't match the mapping (a missing, extra or renamed column);
- a file that isn't valid UTF-8, a BOM, CRLF line endings;
- leading or trailing whitespace in a value, a blank line, a row with the wrong number of cells,
  a duplicate key inside a file;
- a value the target model would reject (look at its validations, not your memory of them).

Blocks are what Nik approves one at a time: one per app or one per logical group (the Dossier
imports used one per employer). Small enough to read in one go, in dependency order.

Marks: an update or soft delete exists only if Nik asked for it. Write each one into `marks` with
his reason. No mark, no update.

### 3. Back up

```bash
[DATABASE_URL=...] bin/rails runner .claude/skills/data-import/scripts/backup.rb <work>
```

It writes `tmp/backups/<db>-<timestamp>.dump`, checks it with `pg_restore --list`, and writes
`<work>/backup.json` with the restore command. If it fails, **stop**: report the error and don't
dry-run or apply until a backup succeeds. Don't work around it (another pg_dump, another folder,
"the transaction protects us"): a transaction protects one block, not a wrong decision found
three blocks later. Restoring is Nik's call; never run `pg_restore` yourself.

### 4. Dry run, then the verifier

Use the import's tool with `DRY_RUN=1` (or the script's dry mode) and make it produce `plan.json`
in the format in `references/formats.md`: one row per source data row, each with one decision:

| Decision | When |
|---|---|
| `create` | No record matches the key. `attrs` as they will be saved. |
| `skip_exists` | A record matches the key. Its ID, and `drift` where its values differ from the source. Not changed. |
| `update` | A record matches **and** the manifest marks the update. `old` → `attrs` per field. |
| `soft_delete` | Marked in the manifest, and the model has `deleted_at`. |
| `refuse` | Anything else: invalid value, ambiguous match, held for Nik, would need a hard delete. With the reason. |

If there's no tool yet:
- for data that will be loaded again (reference data, anything for PROD), build a rake task and
  service in the repo pattern (`lib/tasks/dossier.rake`): `scan` a source into a manifest, `apply`
  it with `DRY_RUN=1` reporting without saving, the dry run being the real run rolled back. Spec
  it first (test-case-design), under the app's commit prefix;
- for a one-off with personal data, a runner script in `<work>/scripts/`, following
  `references/lessons.md` (refuses the wrong database, refuses a block already applied, one
  transaction per block, dry run = rollback).

Write `plan.md` for Nik from `plan.json`. Then have the **import-verifier** subagent check the
plan before anything is applied (`subagent_type: import-verifier`; if that type isn't registered
yet, a general-purpose agent told to follow `.claude/agents/import-verifier.md`, and say so):

> Phase: pre. Work folder: `<work>`. Block: `<block>` (or all). Target: `<db>` (`DATABASE_URL=...` if not development).

Save its report verbatim as `<work>/verify-pre-<block>.md`. A `BLOCKING` finding stops that
block: fix the plan (or the tool), re-run the dry run and the verifier, and don't ask Nik for an
OK on a plan the verifier blocked.

### 5. Nik's OK, per block

Show Nik, per block: the counts by decision; every create (a table, or the count and the first
few if there are many); every update and soft delete with old → new; every refusal with its
reason; the drift list; the verifier's LISTED findings. Then ask: "OK to apply block `<block>` to
`<db>`?" Stop and wait.

Only an explicit OK for that block counts ("OK", "OK cookbook", "go ahead with all four" after
seeing all four). Record it in `approvals.json` with his words and the time. Questions, edits or
silence are not an OK: a change to the plan means a new dry run, a new verifier report and a new
OK. An OK given **in advance** counts only for a throwaway database Nik named (an eval or
rehearsal database), never for development or PROD; record it with `"in_advance": true`.

### 6. Apply, one block at a time

For each approved block, in order:

```bash
[DATABASE_URL=...] bin/rails runner .claude/skills/data-import/scripts/db_state.rb snapshot <work>/snapshot-before-<block>.json <tables> <side_tables>
[DATABASE_URL=...] bin/rails runner .claude/skills/data-import/scripts/preflight.rb <work> <block>
```

After changing `preflight.rb`, run its tests on development (they refuse a `_test` database, so CI
can't run them): `bin/rails runner .claude/skills/data-import/scripts/test_preflight.rb`. Every case
must PASS.

`REFUSED` means don't apply: fix what it lists (often: ask Nik, or re-run the verifier). On `GO`,
apply the block with the same tool and arguments as the dry run, without `DRY_RUN`: one
transaction, through the models; any error rolls the whole block back and stops the import. Then
check the tool reported the same counts as the plan.

### 7. Log

Write the block into `log.json` (and `log.md`): every saved record with the ID the import code got
back from the model, every skip with the existing ID, every refusal, the warnings, the backup path
and the restore command. Never fill `records` from a database diff.

### 8. The verifier, after each block

> Phase: post. Work folder: `<work>`. Block: `<block>`. Target: `<db>`.

Save its report as `<work>/verify-post-<block>.md`. On `BLOCKING`, **stop**: don't apply the next
block (preflight refuses it anyway), show Nik the findings, the backup and the restore command,
and let him decide. On `BLOCKING: none`, go on to the next block (back to step 6).

### 9. Check report

Write `<work>/check.md` (format in `references/formats.md`) and give Nik a short summary: per
block the counts by decision, the verifier's findings, the time taken, and where the backup is.
For a re-runnable import, run the dry run once more: every row should now be `skip_exists`, with
0 creates. Say so, or show what isn't.

## PROD

Claude doesn't run imports against PROD. Produce for Nik: the exact commands (dry run, apply per
block, the read-only snapshot and diff), the plan from a dev rehearsal of the same source, and
the question "Which backup method for PROD?" until deploy-readiness has decided it. The verifier
can check PROD output Nik pastes back.
