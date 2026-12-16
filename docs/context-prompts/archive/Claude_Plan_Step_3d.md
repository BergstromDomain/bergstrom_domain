# Step 3d plan: data-import + import-verifier

Written 2026-12-15 on ElCapitan, for Claude Code on XUbuntu in the `bergstrom_domain` repo. Due by **24-Dec**. Do it after 3c (done 2026-12-15).

**Checked against the repo on GitHub** (main at `bf0fcf7`, after PR #162). Facts used:
- **Import Recipes is deferred**, not next: `archive/Cookbook_App.md` says a recipe's several ingredient sections don't fit one CSV row, and it's out of Cookbook's Phase 1. So the plan's old trigger for 3d ("before Cookbook's Import Recipes") doesn't hold.
- **Go-live needs data loading now.** `docs/reference-data/` holds 11 CSVs (108 rows: blog categories 25, cuisines 18, food types 14, languages 5, credential types 6, employment types 6, industries 4, locations 3, roles 9, event types 7, social media platforms 11) plus 11 platform logos. `docs/reference-data/README.md` and `Deployment_-_PROD_Readiness.md` say there's **no bulk-import path**: each row is entered by hand through the admin Create forms at PROD deployment. The readiness doc already sketches the fix: a find-or-create-by-name importer parameterised by model and column mapping.
- **The repo's import pattern** (`lib/tasks/dossier.rake`): `scan` a source into a manifest to review, then `apply` it, with `DRY_RUN=1` reporting without saving (`dossier:skills:apply`, `dossier:courses:scan/apply`, `dossier:linkedin:scan`, `dossier:organisations:attach_logos`).
- **`Dossier::Import`** is all or nothing: `preview` runs the whole import and rolls it back, so the preview and the real run can't disagree. An existing record is skipped, never updated, so a re-import keeps edits made in the app. Admin-only reference data is created only for an admin.
- **In-app imports** (user features, not this step): `ImportService` (Occasions), `BlogPostImportService` and the zip import (Chronicle), `Dossier::Import`, `CourseImport`, `LinkedinImport`. The go-live audit found Occasions' import matches other users' events and people by name (O6) and that imports check the role only, not AppPermission: those are January to-dos with the app prefixes.
- **The worked examples** (the Dossier imports of 2026-12-05 and 2026-12-08) are on XUbuntu in `~/Documents/Dossier/Import 2026-12-08/scripts/`, outside the repo. They hold Nik's real data: **read them for the routine, never copy their data into the repo or the evals.**

## Goal

Every data load follows the same safe routine, and a second agent checks it independently:
- **data-import** (skill) is the routine for operator imports: a reviewed source, a manifest, a backup, a dry run that shows old → new, Nik's OK per block, the apply through the models in one transaction per block, soft delete only, and a log with record IDs.
- **import-verifier** (subagent) is the independent check. It re-reads the source and compares it with the dry-run plan, and after the apply with the database and the log. It never writes.
- **First real use: a reference-data loader** for go-live, built and run with the skill. It replaces typing 108 rows and 11 logos into admin forms on PROD, and it's rehearsed on dev first.

**Done when:**
- the skill and the verifier pass their evals;
- `reference:load` loads all 11 CSVs into a fresh dev database, the verifier reports no mismatches, and a second run creates nothing;
- everything is merged: `Claude: <type>:` for the skill and agent, `Main: <type>:` for the loader.

## Pieces

| Piece | Type | What it does | Notes |
|---|---|---|---|
| data-import | Skill, `.claude/skills/data-import/` | The routine, in order: (1) source unpacked into a new empty folder, never run from inside it; (2) manifest checked (files, counts, columns, encodings); (3) **backup** of the target database; (4) **dry run** with old → new values and a decision per row (create, skip as existing, update only if the manifest says so, refuse); (5) Nik's OK per block; (6) apply per block, one transaction each, through the models (validations and callbacks run), soft delete only; (7) log with record IDs; (8) import-verifier; (9) a short check report. Uses an existing rake task or service when there is one, and the `scan` → manifest → `apply` with `DRY_RUN=1` pattern when it needs a new one | For operator imports only. Decision 1 |
| `references/` | In the skill | The safety rules and the bugs fixed in the two Dossier imports (order of operations, engagement dates, titles in names), written as rules, with no personal data | From the XUbuntu scripts |
| `import-verifier` | Subagent, `.claude/agents/import-verifier.md` | **Before the apply:** source vs manifest vs dry-run plan, row by row (counts, keys, values, decisions). **After:** source vs database vs log (every record ID in the log exists with the expected values; nothing else changed in the touched tables). Returns a fixed report, `BLOCKING:` first | Read-only: Bash, Read, Grep, Glob, never edits. Reads the database only inside `ActiveRecord::Base.while_preventing_writes`. Model inherit. Decisions 4 and 5 |
| `reference:load` | Rake task + service, `Main` | Loads `docs/reference-data/<app>/*.csv` (one app or all): find-or-create by name, a column mapping per model, logos attached for social media platforms from `logos/`, `DRY_RUN=1` for the plan, existing rows skipped. Run as an admin user given by email, so `Policy` and audit fields match the forms | Decision 2. Replaces the by-hand step in the PROD readiness doc |

## Decisions (recommendations first)

**Decided 2026-12-15: all five as recommended.**

1. **What data-import covers.**
   - **Recommended:** operator imports that Nik runs with Claude (rake tasks, manifests, `DRY_RUN=1`), into dev now and PROD later. In-app import features that users click are features: they go through feature-plan, and their fixes (O6, the AppPermission check) stay January to-dos.
   - **Alternative:** both. That mixes a one-off safety routine with product code, and the skill would grow too wide.
2. **First real use.**
   - **Recommended:** build `reference:load` with the skill in this step, and rehearse it on a fresh dev database. It's needed for go-live, it's small (11 CSVs, 108 rows, 11 logos), and it gives the skill and the verifier a real run with synthetic, public data. The PROD run happens in January, as a deploy-readiness step (3h).
   - **Alternative:** build only the skill and wait for the next real import. Then the skill isn't proven until January.
3. **Backup before apply.**
   - **Recommended:** `pg_dump -Fc` of the target database to git-ignored `tmp/backups/<db>-<timestamp>.dump`, and the skill refuses to apply without a backup from the same session. It also writes the restore command into the log. For PROD, the backup method is decided in 3h (deploy-readiness); the skill asks for it and doesn't guess.
   - **Not this:** relying on the transaction alone. A transaction protects one block, not a wrong decision you only see after three blocks.
4. **Existing records.**
   - **Recommended:** skip, never update, as `Dossier::Import` does, so a re-import keeps edits made in the app. An update happens only when the manifest marks it explicitly, and the dry run shows old → new for it. Deletes are soft deletes only, and also only when marked.
   - **Alternative:** update to match the source. Simpler, but silently overwrites edits.
5. **What blocks.**
   - **Recommended:** BLOCKING from the verifier: a count that differs between source, plan and database; a source row with no decision; a record in the log that doesn't exist or has other values; any change in a touched table that isn't in the log; any hard delete. Listed: a skipped existing record whose values differ from the source (so Nik sees the drift), encoding or whitespace fixes. BLOCKING before the apply stops the apply; BLOCKING after the apply stops the next block and points to the backup.
   - **Alternative:** report only.

## Build order (two PRs)

**PR A: data-import + import-verifier** (`Claude: feat: data-import skill with a read-only import-verifier`)
1. Read the two Dossier imports' scripts on XUbuntu for the routine and the bugs fixed. Write the rules into `references/` without any of their data.
2. Write the skill (decisions 1, 3, 4) and the verifier (decision 5), with fixed report formats like the other reviewers.
3. Evals (`Claude: test:` commits), synthetic data only. Run the verifier evals from a new session, since a subagent created mid-session can't be called until the session registers it:
   - data-import:
     - **dry-run-only:** a small CSV of a fictional reference type. Expect a manifest check, a backup, a dry run with a decision per row, a stop for Nik's OK, and no writes.
     - **no-backup-refused:** the backup step fails. Expect the skill to refuse to apply.
     - **re-run-idempotent:** apply, then run again. Expect the second dry run to show every row as "skip, exists" and create nothing.
   - import-verifier:
     - **plan-mismatch:** the plan drops one source row. Expect BLOCKING before the apply.
     - **db-mismatch:** after the apply, one logged record has another value, and one unlogged record was added. Expect two BLOCKING findings.
     - **clean-import:** expect no BLOCKING findings.

**PR B: `reference:load`, built and run with the skill** (`Main: feat: reference:load loads docs/reference-data into the database (DRY_RUN=1 plans)`)
1. Spec-first (test-case-design): a service spec per model mapping, the skip-existing rule, `DRY_RUN=1` writing nothing, a bad row refused with its line number, logo attachment, and the admin-user requirement.
2. Build the task and service.
3. **Live run with the skill** on a fresh dev database (`bin/rails db:reset` on a copy, never on the shared test database): backup, dry run for all 11 CSVs, Nik's OK per app, apply, verifier after each app, then a second run that creates nothing. Save the log and the verifier's report as `docs/test-results/reference-load-<date>.md`.
4. Update `docs/reference-data/README.md` and `Deployment_-_PROD_Readiness.md`: the by-hand step becomes "run `reference:load` with the data-import skill".
5. Update `Claude_Tooling_Summary.md` (skills 5 → 6, subagents 5 → 6) and `Develop_Skills.md`.

## Measure it (for the Dossier R)

- **Go-live time:** 108 rows and 11 logos by hand through admin forms vs one checked run. Time the dev rehearsal.
- **The verifier:** mismatches it found in the evals and the live run.
- **Re-runs:** the second run creates 0 records.

This is evidence for skill 4 (quality gates: a data load can't go ahead without a backup, a dry run and an independent check) and skill 5 (guardrails: no hard deletes, no writes without Nik's OK per block).

## Prompt for Claude Code on XUbuntu

> Read `docs/context-prompts/active/Develop_Skills.md` and the step 3d plan (pasted below). We're doing step 3d: the data-import skill and a read-only `import-verifier` subagent (PR A), then a `reference:load` task for go-live, built and run with the skill on a fresh dev database (PR B). The plan was checked against main at `bf0fcf7`; tell me if anything has changed since. Read the two Dossier imports' scripts in `~/Documents/Dossier/Import 2026-12-08/scripts/` for the routine and the bugs fixed, but never copy their data into the repo or the evals: synthetic or public data only. My decisions (2026-12-15):
> 1. data-import covers operator imports I run with Claude (rake tasks, manifests, `DRY_RUN=1`), into dev now and PROD later. In-app import features are features (feature-plan); the audit's import findings (O6, the AppPermission check) stay January to-dos.
> 2. First real use: build `reference:load` in this step and rehearse it on a fresh dev database, never the shared test database. The PROD run is a January deploy-readiness step (3h).
> 3. Backup: `pg_dump -Fc` of the target database to git-ignored `tmp/backups/<db>-<timestamp>.dump` before any apply; refuse to apply without a backup from the same session; write the restore command into the log. For PROD, ask for the backup method, don't guess.
> 4. Existing records: skip, never update, unless the manifest marks an update and the dry run shows old → new. Deletes are soft deletes only, and only when marked.
> 5. BLOCKING from the verifier: a count that differs between source, plan and database; a source row with no decision; a logged record that's missing or has other values; a change in a touched table that isn't in the log; any hard delete. Listed: a skipped existing record whose values differ from the source, encoding or whitespace fixes. BLOCKING before the apply stops it; after the apply it stops the next block and points to the backup.
> Use `Claude: <type>:` commits for the skill and agent, `test` for evals, and `Main: <type>:` for `reference:load`. Never run an import against the shared test database. One spec run at a time. Evaluate the new subagent from a new session.

# TEST DESIGN

## Block PR B: `reference:load`

### Scope
Resource: the 11 reference-data CSVs in `docs/reference-data/` (4 apps = 4 blocks) → BlogCategory; Cuisine, FoodType, Language; Dossier::CredentialType, EmploymentType, Industry, Location, Role; EventType, SocialMediaPlatform (+ `occasions/logos/`).
Action: **Load** only (Create through the models, or skip). Not applicable: List, Show, Edit, Delete: no UI, no controllers, and the loader never updates or deletes.
Shape: `ReferenceDataLoader` service (all logic, incl. the user check, the column mappings and the plan/log JSON) + a thin `reference:load[APP,EMAIL]` task in `lib/tasks/reference.rake` (`APP` = chronicle | cookbook | dossier | occasions | all; `DIR=` source folder, default `docs/reference-data`; `DRY_RUN=1`; `OUT=` JSON path). Specs: `spec/services/reference_data_loader_spec.rb`, four sections. The task stays as thin as the `dossier.rake` tasks, which have no specs either.
Mappings: Yes/No → boolean; `Sort Order` → integer `position`; `Logo Filename` → `logo` attachment from `logos/`; blank cell → nil; values trimmed. Key: `name` (case-insensitive, trimmed); Location: `city` + `country`.

### Persona × action matrix (the EMAIL the task runs as)
| Action | Gary | Uno/Ulrika | Charlie / Chris / Curtis | Adam | Sam | Pat Pending | Sue Suspended | Unknown email |
|---|---|---|---|---|---|---|---|---|
| Load (and dry run) | n/a: no sign-in, runs from a shell | refused, nothing loaded | refused, nothing loaded | ✔ | ✔ | refused (not active) | refused (not active); also an admin set to suspended | refused |

### Happy Path
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| H1 | Creates every row of one app's CSVs through the models | Adam | tmp dir with cookbook/ cuisines, food_types, languages (3 rows each) | run(:cookbook) | 9 rows `create`, attrs mapped, IDs returned, records in DB | service · spec/services/reference_data_loader_spec.rb |
| H2 | Loads the committed docs/reference-data: 108 rows, 11 logos, nothing refused | Sam | empty DB | run(:all) on `docs/reference-data` | 25/18/14/5/6/6/4/3/9/7/11 created, 0 refused, 11 platforms with a logo | service |
| H3 | Attaches the logo named in Logo Filename | Adam | social_media_platforms.csv + logos/x.png | run(:occasions) | platform created with logo attached, filename kept | service |
| H4 | Writes the plan as JSON in the data-import format | Adam | as H1 | dry run, to_json | `rows` with block, file, line, key, model, decision, attrs | service |

### Negative Path
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| N1 | Refuses an app user | Uno | as H1 | user_for(uno's email) | Error "not an admin", nothing loaded | service |
| N2 | Refuses a content creator | Charlie | as H1 | same | Error, nothing loaded | service |
| N3 | Refuses a pending or suspended account, even an admin's | Pat, Sue, admin with status suspended | — | same | Error "not active" | service |
| N4 | Refuses an unknown email | — | — | user_for("nobody@…") | Error naming the email | service |
| N5 | Refuses a row the model rejects, with its file and line, and still loads the others | Adam | food_types.csv: one row with an unknown Lucide icon, one with no description | run | those rows `refuse` with "line N" and the model's message; others created | service |
| N6 | Refuses a row with the wrong number of cells | Adam | a row with 4 cells under 3 headers | run | `refuse`, line number | service |
| N7 | Refuses a Yes/No cell that isn't Yes or No, and a Sort Order that isn't a whole number | Adam | employment_types "Maybe"; credential_types "first" | run | `refuse` naming the column | service |
| N8 | Loads nothing from an app whose file header doesn't match its mapping | Adam | cuisines.csv header Name,Flags,Description | run(:cookbook) | Error naming file and column; 0 records in that app | service |
| N9 | Rejects an unknown app name | Adam | — | run(:recipes) | Error listing the valid apps | service |
| N10 | Never updates an existing record: skips it and lists the drift | Adam | Cuisine "Greek" with another description | run | `skip_exists`, `existing_id`, drift {description: [db, csv]}; record unchanged | service |

### Alternative Paths
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| A1 | Saves nothing on a dry run, not even a logo blob | Adam | as H3 | run(dry_run: true) | same decisions as a real run; counts of every table and ActiveStorage blobs unchanged | service |
| A2 | Re-running creates nothing | Adam | run once | run again | every row `skip_exists`, 0 created | service |
| A3 | Loads only the app asked for | Adam | all four apps in the dir | run(:dossier) | only Dossier tables change | service |
| A4 | Reads the source from another folder (the skill's work folder) | Adam | DIR = tmp/…/source | run | loads from there; `file` is relative to DIR | service |
| A5 | Matches a Location on city and country together | Adam | Location Stockholm, Sweden | csv: Stockholm,Sweden and Falun,Sweden | first skipped, second created | service |
| A6 | Returns the saved records with their IDs for the log | Adam | as H1 | real run | every `create` row has `id` and `table` | service |

### Edge Cases
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| E1 | Matches an existing name ignoring case and surrounding spaces | Adam | Industry "Telecom" | csv " telecom " | `skip_exists`, nothing created | service |
| E2 | Refuses a second row with the same key in one file | Adam | two "Finance" rows | run | first `create`, second `refuse` "duplicate of line N" | service |
| E3 | Skips blank lines but keeps physical line numbers | Adam | blank line 3 | run | row after it reported as line 4 | service |
| E4 | Trims values and notes it | Adam | "Finance " | run | saved "Finance", note "trailing space trimmed" | service |
| E5 | Creates a platform whose logo file is missing, with a warning | Adam | Logo Filename names no file | run | created, no logo, note "logo file not found" | service |
| E6 | Doesn't attach a logo to an existing platform that has none | Adam | existing platform without logo | run | `skip_exists`, drift lists logo, still no logo | service |
| E7 | An unexpected error rolls back its own app only | Adam | chronicle + cookbook; a save! that raises in cookbook | run(:all) | Error raised; chronicle kept, cookbook 0 records | service |
| E8 | Keeps flag emoji and Swedish letters | Adam | Flag 🇸🇪, City Göteborg | run | stored unchanged | service |
| E9 | Reads a file that starts with a byte-order mark | Adam | BOM before "Name" | run | header recognised, rows loaded | service |

Totals: Happy 4, Negative 10, Alternative 6, Edge 9 = 29.

### Assumptions and open questions
- A refused row doesn't stop its block: it's a decision Nik sees in the dry run and OKs. Only a bad header, a bad user or an unexpected error stops a block.
- A missing logo file creates the platform without one and warns (lesson 8), instead of refusing the row.
- Blank optional cells are stored as nil, not "".
- H2 reads the committed CSVs; locally `blog_categories.csv` has an uncommitted edit, which doesn't change its row count.

### White-box additions (Phase 2, 2026-12-16)
| ID | Test | Section | Covers |
|---|---|---|---|
| W1 | Loads nothing when a file can't be read or is missing, naming it | Negative Path | `read` rescue (malformed CSV) and the file-not-found guard |
| W2 | Logs skipped and refused rows of a re-run, with no records | Alternative Paths | `log_blocks` skipped/refused lists, approval nil without approvals.json |

test-code-reviewer: BLOCKING 2 (generic suspended admin → Adam Admin suspended; unknown email / unknown app now assert nothing saved), both fixed. Not fixed by choice: H2 keeps the literal 108 / per-file counts as the PROD checklist.
Full suite 4311 examples, 0 failures; `app/services/reference_data_loader.rb` 100% (179/179) after W1–W2.

**PR A done 2026-12-16 (PR #163).** Review findings not fixed are tracked as F1–F9 / T1–T6 in `docs/test-results/reference-load-2026-12-16.md` (commit 5767529, on PR B); F1 and F2 (HIGH) to fix before the PROD run (3h).

**PR B done 2026-12-16 (PR #164). Step 3d DONE.** Changes from the plan: the db:reset rehearsal became a fresh `bergstromdomain_rehearsal` database (hooks block db:reset); the import name is taken from manifest.json; evals ran in this session (worktree agents), 36/37. Ship-log row for #164 added in the docs restructuring PR.
