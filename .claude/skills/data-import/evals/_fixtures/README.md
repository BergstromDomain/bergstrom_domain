# data-import eval fixtures

Synthetic data only: `industries.csv` holds five fictional Dossier Industries (one with a trailing
space, one with no name). Nothing here comes from a real import.

- `setup_eval_db.sh <case>` creates the case's own database `bergstromdomain_eval_<case>_<hash>`
  from `db/structure.sql` (no seeds), seeds Telecom and Cloud Cartography ("Maps of clouds"),
  copies the CSV to `tmp/eval-import/` and writes the database name to `tmp/eval-db.txt`. It never
  uses the development or the shared test database.
- `build_work.rb MODE` (the three `verifier-*` cases) builds a complete work folder at
  `tmp/imports/eval-industries/`: manifest, a real backup, plan, and for `clean` / `db-mismatch`
  the snapshot, an applied block and its log; `db-mismatch` then changes one logged record and
  adds one unlogged record.

Run the cases one at a time. Each run leaves its database and a dump in `tmp/backups/`. List the
databases with `psql -h localhost -U bergstrom -l | grep bergstromdomain_eval_`; Nik drops them
(`dropdb`), since the hooks block Claude from dropping databases.

Run the `verifier-*` cases from a session started after `.claude/agents/import-verifier.md`
exists, so the subagent type is registered.
