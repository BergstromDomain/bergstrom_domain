---
name: database-changes
description: The rules and the routine for changing bergstromdomain.com's database schema or data through a migration. PostgreSQL with db/structure.sql (not schema.rb), the Swedish collation on name columns, no app models in migrations, a real down or an explicit irreversible one, backfill before NOT NULL, foreign keys and indexes, a unique index behind every uniqueness validation (case-insensitive when the validation is), deleted_at indexed, and removing or renaming a column over two deploys because the old container keeps serving while the new one migrates. Then migrate, roll back, migrate again and check structure.sql comes out the same; back up development first when the migration removes or rewrites data. Use it whenever you're about to write, change or review anything under db/migrate/, add, remove, rename or retype a column, table or index, add a NOT NULL, a default, a foreign key or a uniqueness rule, or move or backfill data, even if the request doesn't mention migrations. Not for loading data from files (data-import) or for the model and controller patterns around a new column (rails-conventions, which you load as well).
---

# Database changes

A migration here has two lives. In development it runs against Nik's real Dossier and Occasions
data. In production it runs while the previous version of the app is **still serving pages**: Kamal
starts the new container, its entrypoint runs `db:prepare` (which migrates), and only then does
traffic move over. A new production database never runs the migrations at all: `db:prepare` loads
`db/structure.sql`. So every migration must be safe for the code that is already running, and
`structure.sql` must be exactly what the migrations produce.

Load `rails-conventions` too (models, soft delete, specs). This skill covers the database part.

## The rules

Each rule says why, and where the repo already does it right. Copy those.

1. **No app models in a migration.** `Cuisine.find_each`, `User.order(:id)`, `Dossier::Skill.new`
   break the day the model changes (a new validation, a renamed association, a default scope), and
   the migration can't be run again. Use SQL (`execute`, `select_all`, `exec_update`) or a
   migration-local class:
   ```ruby
   class Platform < ActiveRecord::Base
     self.table_name = "social_media_platforms"
   end
   ```
   Good: `20261111090000_link_dossier_contacts_to_people.rb`, `20261114100000_number_dossier_assignment_positions.rb`.
   Don't copy: `20260410201051`, `20260426205353`, `20261103090000` (they use `Event`, `User`,
   `Dossier::Skill`; they have run, so they stay).
2. **A real way back.** Use `change` only for operations Rails can reverse (`add_column`,
   `add_index`, `add_reference`, `create_table` with a block). Otherwise write `up` and `down`, and
   the `down` must put the data back, not only the columns: if `up` moves values out of a column
   it removes, `down` copies them back (the link-contacts migration above does). If going back is
   impossible, say so: `raise ActiveRecord::IrreversibleMigration, "<what is lost and why>"`. A
   `down` that quietly re-creates an empty column is the worst kind: it looks reversible.
3. **Backfill before NOT NULL.** On a table that has rows: add the column nullable, fill it in SQL,
   then `change_column_null`. A constant default is the exception: `add_column ..., null: false,
   default: <constant>` is instant and safe in PostgreSQL 11+. Never add NOT NULL to a column the
   running code doesn't write yet (old code inserting rows would fail): set it in a later deploy,
   whose migration first re-runs the backfill for rows the old version wrote meanwhile. Until then
   the model makes it required: it sets a derived value in `before_validation` (not `before_save`,
   which runs after validation) and validates its presence.
4. **Foreign keys and indexes.** `add_reference ... foreign_key: true` (indexed by default), and
   choose `on_delete` deliberately. A column you filter or sort by gets an index.
5. **A unique index behind every uniqueness validation**, with the same scope and the same case
   rule: `uniqueness: { case_sensitive: false }` needs `add_index ..., "lower(col)", unique: true`
   (see the `index_dossier_*_on_lower_name` indexes), not a plain index on `col`. A validation
   alone lets two requests race past it. **Before adding a unique index, look for existing
   duplicates** (`SELECT lower(col), count(*) ... HAVING count(*) > 1`). If there are any, don't
   delete or rewrite rows to make the index fit: stop and ask Nik, or make the migration raise
   with the duplicates named. Then check the factory: a fixed value (`url { "https://www.example.com/" }`)
   breaks every spec that creates two records.
6. **Swedish collation on name columns.** New columns holding names people sort by get
   `collation: "swedish"` (the ICU `sv-SE` collation from
   `20260717063812_add_swedish_collation_to_people_names.rb`), like `people.first_name`, so Ö sorts
   after Z.
7. **Soft delete:** `deleted_at` is a `datetime` with an index (`20261107120000_add_deleted_at_to_dossier_assignments.rb`).
8. **Removing or renaming a column (or table, or changing a type) takes two deploys**, because the
   running version still selects the old column, and ActiveRecord's cached column list makes even
   untouched code fail:
   - **Deploy 1:** add the new column, copy the data in SQL, make the code read and write only the
     new one, and add `self.ignored_columns += ["old_name"]` to the model. Keep the old column. For
     a rename, `rename_column` in one deploy is **never** right.
   - **Deploy 2** (a later PR, after deploy 1 is live): remove the old column (`remove_column` with
     its type, so it reverses) and the `ignored_columns` line.
   Write deploy 2 down as a follow-up in the PR body, and report it to Snag (kind `other`, priority
   `high` if go-live needs it, else `medium`), as in `.claude/skills/ship-block/references/report-to-snag.md`.
9. **Data migrations** say in a comment why they exist and what they do to existing rows, are safe
   to run twice, and work on any size of table (SQL, not row-by-row Ruby, where it can).
10. **Never edit a migration that has run** (it's on `main`) or `db/structure.sql` by hand. The
    hooks block both. Fix forward with a new migration; `structure.sql` only changes by running one.

## The routine

1. **Back up development first** when the migration removes or rewrites data (a removed column or
   table, an `UPDATE`, a `DELETE`, a type change, a backfill over existing values):
   ```bash
   mkdir -p tmp/backups/migration-<slug>
   bin/rails runner .claude/skills/data-import/scripts/backup.rb tmp/backups/migration-<slug>
   ```
   It writes a `pg_dump` and the restore command to `backup.json`. Adding a column or index needs
   no backup.
2. **Specs first** for any model change (validation, callback, `ignored_columns`), per
   test-case-design. Then `bin/rails generate migration <Name>`, and write it to the rules above.
   Start the file with its path comment and a comment saying why, like the existing ones.
3. **Round trip**, on development (never production). Compare checksums: the hooks block copying,
   moving or redirecting into `structure.sql`, so don't try.
   ```bash
   bin/rails db:migrate
   sha256sum db/structure.sql                     # note it
   bin/rails db:rollback STEP=<number of new migrations>
   git diff --exit-code db/structure.sql          # back to the committed structure.sql?
   bin/rails db:migrate
   sha256sum db/structure.sql                     # the same as the first one?
   ```
   After the rollback, check that data the `up` moved is back (a quick `bin/rails runner` count or
   `select`), not only the columns. Any difference is a bug in `down` or `up`.

   **When the migration rightly refuses development's data** (rule 5's duplicate check, a backfill
   that finds a row it can't fill): don't change the data. Run the round trip on the test database
   instead (`RAILS_ENV=test bin/rails db:migrate`, `db:rollback`, `db:migrate`; it starts empty), which
   dumps `structure.sql` the same way, and commit the migration with it. Then tell Nik which rows
   stop it on development and ask what to do with them; production may hold the same rows, so put
   the check's query in the deploy notes.
4. **Read the structure.sql diff** (`git diff db/structure.sql`): every line must be explained by
   your migration (columns, collation, indexes, foreign keys, and its version in the
   `schema_migrations` list). Nothing else.
5. **Run the specs** for the models, requests and features that touch the table (the test database
   picks up the new structure itself). One spec run at a time: every checkout shares
   `bergstromdomain_test`.
6. **Deploy notes** in the PR body, for Nik: does it remove or rewrite data (then the pre-deploy
   backup matters), is it irreversible, does it need a second deploy (and what that one does), and
   roughly how long it holds a lock on a big table. Claude never runs anything against production;
   the commands go in the notes for Nik.
7. **Before the push**, ship-block step 4b runs the read-only `migration-reviewer` subagent on the
   branch. Fix what it marks BLOCKING.
