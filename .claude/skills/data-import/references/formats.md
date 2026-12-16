# Work folder file formats

Every import has one work folder. The import-verifier and `scripts/preflight.rb` read these files,
so keep the field names exactly as below. JSON files are UTF-8, pretty-printed.

| File | Written by | When |
|---|---|---|
| `source/` | you (unpacked or copied, never edited) | step 1 |
| `manifest.json` | you | step 2 |
| `backup.json` | `scripts/backup.rb` | step 3 |
| `plan.json`, `plan.md` | the import's dry run, then you | step 4 |
| `verify-pre-<block>.md` | you, saving the verifier's report verbatim | step 4 |
| `approvals.json` | you, quoting Nik | step 5 |
| `snapshot-before-<block>.json` | `scripts/db_state.rb snapshot` | step 6 |
| `log.json`, `log.md` | the import's apply, then you | steps 6–7 |
| `verify-post-<block>.md` | you, saving the verifier's report verbatim | step 8 |
| `check.md` | you | step 9 |

## manifest.json

```json
{
  "import": "reference-load-2026-12-16",
  "source_root": "tmp/imports/reference-load-2026-12-16/source",
  "target_database": "bergstromdomain_rehearsal",
  "tool": "bin/rails reference:load[all,EMAIL]",
  "files": [
    {
      "path": "cookbook/cuisines.csv",
      "bytes": 812,
      "sha256": "…",
      "encoding": "UTF-8",
      "bom": false,
      "line_endings": "LF",
      "header": ["Name", "Flag", "Description"],
      "rows": 18,
      "block": "cookbook",
      "model": "Cuisine",
      "table": "cuisines",
      "key": ["name"],
      "columns": { "Name": "name", "Flag": "flag", "Description": "description" }
    }
  ],
  "side_tables": ["friendly_id_slugs", "active_storage_attachments", "active_storage_blobs"],
  "marks": [
    { "file": "cookbook/cuisines.csv", "line": 7, "action": "update", "fields": ["description"], "why": "Nik, 2026-12-16: new wording" }
  ],
  "notes": ["blog_categories.csv line 3: trailing space in Description"]
}
```

- `rows` counts data rows: not the header, not blank lines. A blank line in the middle of a file is
  a note, not a row.
- `key` is the attribute(s) that identify an existing record (find-or-create). Matching is
  case-insensitive after trimming, as the models' uniqueness validations are.
- `side_tables` are tables a model's callbacks write to (friendly_id slug history, Active Storage).
  Each new row in one must belong to a record in the log.
- `marks` is the only place an update or a soft delete can come from. No mark, no update.

## plan.json

One row per source data row, in source order. Nothing else.

```json
{
  "import": "reference-load-2026-12-16",
  "database": "bergstromdomain_rehearsal",
  "dry_run_at": "2026-12-16T09:12:00Z",
  "rows": [
    { "block": "cookbook", "file": "cookbook/cuisines.csv", "line": 2, "key": "Argentinian",
      "model": "Cuisine", "decision": "create",
      "attrs": { "name": "Argentinian", "flag": "🇦🇷", "description": "Recipes from Argentina" } },
    { "block": "cookbook", "file": "cookbook/cuisines.csv", "line": 3, "key": "Australian",
      "model": "Cuisine", "decision": "skip_exists", "existing_id": 4,
      "drift": { "description": ["Food from Australia", "Recipes from Australia"] } },
    { "block": "cookbook", "file": "cookbook/cuisines.csv", "line": 7, "key": "Danish",
      "model": "Cuisine", "decision": "update", "existing_id": 9,
      "old": { "description": "Danish food" }, "attrs": { "description": "Recipes from Denmark" } },
    { "block": "cookbook", "file": "cookbook/cuisines.csv", "line": 12, "key": "",
      "model": "Cuisine", "decision": "refuse", "reason": "Name is empty: Cuisine validates its presence" }
  ]
}
```

- `line` is the physical line number in the file (the header is line 1).
- `table` (optional) is the model's table; `reference:load` writes it on every row.
- `decision` is one of `create`, `skip_exists`, `update`, `soft_delete`, `refuse`. Never a hard delete.
- `create` and `update` carry `attrs` as they will be saved (after normalisation). `update` and
  `soft_delete` carry `existing_id`, and `update` carries `old` for every field in `attrs`.
- `skip_exists` carries `existing_id` and `drift` (`{field: [db value, source value]}`) when the
  source differs from the record. Drift is listed for Nik; it is not changed.
- `refuse` carries `reason`, naming the field and the rule.
- `notes` (optional, any row): normalisations made, e.g. `"trailing space trimmed in description"`.

`plan.md` is the same plan for Nik: one section per block with the counts by decision, then a
table of every create, update (old → new per field), soft delete and refusal, then the drift list.
Skips without drift are counted, not listed.

## approvals.json

```json
{
  "approvals": [
    { "block": "cookbook", "database": "bergstromdomain_rehearsal",
      "quote": "OK cookbook", "given_at": "2026-12-16T09:20:00Z", "in_advance": false }
  ]
}
```

`quote` is Nik's words, verbatim. `in_advance: true` is allowed only for a throwaway database (an
eval or rehearsal database Nik named), never for development or PROD; see SKILL.md step 5.

## log.json

```json
{
  "import": "reference-load-2026-12-16",
  "database": "bergstromdomain_rehearsal",
  "backup": "tmp/backups/bergstromdomain_rehearsal-20261216T091000Z.dump",
  "restore": "pg_restore --clean --if-exists -h localhost -U bergstrom -d bergstromdomain_rehearsal tmp/backups/…",
  "blocks": {
    "cookbook": {
      "applied_at": "2026-12-16T09:21:30Z",
      "approval": "OK cookbook",
      "tables": ["cuisines", "food_types", "languages"],
      "records": [
        { "file": "cookbook/cuisines.csv", "line": 2, "key": "Argentinian", "model": "Cuisine",
          "table": "cuisines", "id": 31, "op": "create",
          "attrs": { "name": "Argentinian", "flag": "🇦🇷", "description": "Recipes from Argentina" } }
      ],
      "skipped": [ { "file": "cookbook/cuisines.csv", "line": 3, "key": "Australian", "id": 4 } ],
      "refused": [ { "file": "cookbook/cuisines.csv", "line": 12, "key": "Kiwi", "reason": "…" } ],
      "warnings": []
    }
  }
}
```

- `records` holds every record the apply saved, with the ID the database gave it, from the
  import code itself (the saved model's `id`). Never fill it from a database diff: then the
  verifier's "nothing else changed" check would be checking the log against itself.
- `op` is `create`, `update`, `soft_delete` or `attach` (an Active Storage attachment, with
  `attrs: {"name": "logo", "filename": "…"}` and the owner's `table` and `id`).
- `tables` lists the model tables the block writes to. `side_tables` come from the manifest.

`log.md` is the same for Nik: per block, the counts, then a table `Type | ID | Record` per op,
then the warnings; the backup path and the restore command at the top.

## verify-pre / verify-post

The import-verifier's report, saved verbatim. Its first line after the heading is
`BLOCKING: none` or `BLOCKING: <n>`; `scripts/preflight.rb` reads that line.

## check.md

The short check report (step 9): what was imported, where, when; counts per block and decision;
the verifier's findings and what was done about them; time taken; the backup and restore command;
whether a re-run planned 0 creates. For public or synthetic data it may be saved in the repo
(`docs/test-results/`); for personal data it stays in the work folder.
