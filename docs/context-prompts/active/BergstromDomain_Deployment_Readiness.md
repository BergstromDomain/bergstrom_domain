# Deployment readiness: bergstromdomain.com

* **Updated:** 2026-12-17 (rewritten as a checklist in step 3h; first started 2026-09)
* **Used by:** the `deploy-readiness` skill, which gives every item below a status with evidence and
  saves the result to `docs/test-results/deploy-readiness-<date>.md`.
* **This document holds no statuses.** It says what must be true and where to look. Whether it is
  true today is in the latest readiness report, never here, so the list can't go stale the way the
  first version of this page did (it said SQLite and hand-typed reference data long after both
  changed).

Statuses a report uses: **READY** (checked, with evidence: a `file:line`, a command's output, a
spec), **BLOCKED** (checked, and it's wrong: evidence and the fix), **NEEDS NIK** (a decision or a
check only Nik can make: hosting, DNS, a provider, anything outside the repo), **NOT CHECKED** (could
have been checked but wasn't, with the reason). Nothing is READY without evidence.

---

# DECISIONS

* **Database: PostgreSQL** (decided; `config/database.yml`, `db/structure.sql`). The schema of a new
  database comes from `structure.sql`, not from running the migrations.
* **Backups (Nik, 2026-12-17):** a nightly `pg_dump` plus a copy of the uploaded files, and another
  before every deploy that has a migration. Encrypted (they hold the Dossier), stored off the
  server, kept 30 days. A backup only counts once a restore from it has been tested: once before
  go-live, then every quarter.
* **Who deploys (Nik, 2026-12-17):** GitHub Actions deploys `main` after CI passes, and waits for
  Nik's approval each time. Claude prepares and checks, and never deploys or runs a production
  command; the hooks that stop it stay as they are.
* **Proving the production image starts (Nik, 2026-12-17):** a CI job that builds the Docker image,
  starts it against an empty PostgreSQL database and checks that `/up` answers, background jobs
  run, and no test persona exists. It is **January's first CI/CD task**, built together with the
  production configuration fixes it would otherwise fail on. Not built yet.
* **Reference data** is loaded with `bin/rails reference:load` through the `data-import` skill's
  routine (backup, dry run, verifier, Nik's OK per block), not typed in by hand.

# STILL TO DECIDE (Nik)

* Hosting: which provider and server for Kamal.
* The domain's DNS, and SSL termination: Kamal's proxy with Let's Encrypt, or Cloudflare in front.
* The container registry.
* The email provider (Postmark, SendGrid, SES, …).
* Error tracking and uptime monitoring.
* Uploaded files: stay on the Kamal volume with the backup above, or move to S3/R2.
* Whether any development content (the franchise people and events) belongs in production, or
  production starts empty apart from reference data, the User Guide and the admin account.

---

# CHECKLIST

Each item: what must be true, then where to look. Check the code as it is on the branch being
assessed, not what a doc or memory says about it.

## Security

* **S1 No test accounts in production.** A new production database gets only the real admin,
  from the encrypted credentials, and none of the named test personas or their known password.
  Look: `bin/docker-entrypoint`, `db/seeds.rb`, `db/seeds/admin.rb`, `spec/db/seeds_spec.rb`.
* **S2 HTTPS only.** Production redirects to HTTPS and marks cookies secure, whether SSL ends in
  the app or at a proxy in front of it. Look: `config/environments/production.rb`, `config/deploy.yml`
  (`proxy`).
* **S3 Host names.** Production answers only for its own host names (DNS rebinding protection), and
  the health check still works. Look: `config/environments/production.rb`.
* **S4 Secrets.** Production credentials exist for every key the app reads in production (admin
  account, `secret_key_base`, mail, storage); the master key reaches the container from
  `.kamal/secrets` and no secret is committed. Look: `config/credentials/`, `.kamal/secrets`,
  `config/deploy.yml`, `git grep` for keys. Whether the production values are set is NEEDS NIK.
* **S5 Sign-in respects user status.** Pending and suspended users can't sign in with full rights.
  Look: `SessionsController#create`, `Authentication#start_new_session_for`, their specs.
* **S6 Sign-up sends the verification email** the Sign Up page promises. Look:
  `RegistrationsController#create`, the mailers.
* **S7 No privacy leaks.** Restricted and contacts-only records are hidden from people who mustn't
  see them, in every app. Look: the latest `docs/test-results/permission-audit-*.md`, the apps'
  ToDos files.
* **S8 Scanners green on `main`.** brakeman, bundler-audit and importmap-audit pass. Look: run them
  (they are read-only), or the latest CI run.
* **S9 Development tools stay out of production.** Gems and routes meant for development and tests
  (Bullet, screen-capture evidence, test helpers) aren't loaded or reachable in production. Look:
  `Gemfile` groups, `config/routes.rb`, `config/environments/production.rb`.
* **S10 Security headers.** A Content Security Policy is set, and logs filter passwords and tokens.
  Look: `config/initializers/content_security_policy.rb`, `config/initializers/filter_parameter_logging.rb`.

## Data

* **D1 A new database gets the right schema.** `db:prepare` on an empty production database loads
  `db/structure.sql`, which matches the migrations. Look: `bin/docker-entrypoint`,
  `db/structure.sql`, the latest migration's version in it.
* **D2 Every database production uses is configured.** Each connection that production's
  configuration names (the app's own, and any used by the cache, the job queue or Action Cable)
  has an entry in `config/database.yml`'s production section. Look: `config/database.yml`,
  `config/environments/production.rb`, `config/cache.yml`, `config/cable.yml`, `config/queue.yml`.
  Decided 2026-12-24 (Nik, Option B): one database; the Solid Cache, Queue and Cable tables are
  created by migrations in the app's own database (feature/main-single-database), so production
  names no other connection.
* **D3 The app can reach its database from inside the container.** Host, user and password come
  from the environment and `config/deploy.yml` passes them. Look: `config/database.yml`,
  `config/deploy.yml` (`env`), `.kamal/secrets`. Since feature/main-single-database the host is
  `DB_HOST` (`database.yml` production). Still Nik's: set `DB_HOST` under `env: clear:` in
  `config/deploy.yml`, and add `DB_PASSWORD` under `env: secret:` and to `.kamal/secrets` (today
  only `RAILS_MASTER_KEY` is passed, so production would connect without a password).
* **D4 Reference data is ready to load.** `docs/reference-data/` holds every type production needs,
  and `reference:load` has been rehearsed. Look: `docs/reference-data/README.md`,
  `docs/test-results/reference-load-*.md`.
* **D5 User Guide pages are ready to load.** Look: `docs/user-guide/`, `lib/tasks/guide_pages.rake`.
* **D6 Migrations from the second deploy on** follow the `database-changes` skill and are checked
  by `migration-reviewer` (ship-block step 4b). Look: `.claude/skills/database-changes/`,
  `.claude/skills/ship-block/SKILL.md`.

## Infrastructure

* **I1 A real server** is in `config/deploy.yml`'s `servers`. NEEDS NIK until hosting is chosen.
* **I2 A real registry** with credentials in `config/deploy.yml` and `.kamal/secrets`.
* **I3 Domain and proxy.** `config/deploy.yml`'s `proxy` names the domain and turns on SSL (or says
  where SSL ends instead).
* **I4 DNS** for the domain points at the server. NEEDS NIK: it can't be seen from the repo.
* **I5 The production image builds and starts.** The `Dockerfile` builds, the container boots,
  `/up` answers. Proven by January's CI job (see DECISIONS); until it exists, say how it was
  checked or mark NOT CHECKED. First built by hand on 2026-12-23 (Nik, `docker build`): it builds,
  Chromium renders a PDF with Swedish letters inside it; booting found `lib/rspec_metrics` crashing
  every production start (fixed, PR #201) and then D2 (the missing cache, queue and cable
  databases; fixed, PR #205). Rebuilt from main on 2026-12-24: the app boots in production mode
  (everything eager-loaded, `SECRET_KEY_BASE_DUMMY=1`, no database) and `PdfRenderingService`
  renders an A4 PDF with Swedish letters and its footer. Not yet checked: the container started as
  the web server with a database, answering `/up`.
* **I6 Background jobs run in production**, including the recurring 30-day purge jobs. Look:
  `config/deploy.yml` (`SOLID_QUEUE_IN_PUMA` or a job role), `config/queue.yml`,
  `config/recurring.yml`, `config/environments/production.rb`.
* **I7 Persistent storage.** Uploaded files and anything else written at runtime live on a volume
  that survives a redeploy. Look: `config/storage.yml`, `config/deploy.yml` (`volumes`).
* **I8 The deploy pipeline.** A GitHub Actions workflow deploys `main` after CI, behind Nik's
  approval. Look: `.github/workflows/`.

## Email

* **E1 A provider and its settings** are in production's mailer configuration, with credentials.
  Look: `config/environments/production.rb` (`delivery_method`, `smtp_settings`).
* **E2 Links in emails point to the real domain.** Look: `config/environments/production.rb`
  (`default_url_options`).
* **E3 The sender address and its domain's SPF/DKIM** are set up. Look: `app/mailers/`. The DNS part
  is NEEDS NIK.

## Backup and restore

* **B1 Nightly database backup**, encrypted, off the server, kept 30 days, as decided. Look: a
  script or Kamal accessory/cron in the repo, `config/deploy.yml`.
* **B2 Uploaded files are backed up** the same way. Look: as B1, plus `config/storage.yml`.
* **B3 A backup before every deploy that has a migration.** Look: `.kamal/hooks/pre-deploy` (a
  `.sample` file doesn't run), the deploy workflow.
* **B4 A restore has been tested** from a real backup, with the date and what was checked. NEEDS NIK
  until there's a record of it.

## Monitoring

* **M1 Error tracking** reports exceptions from production. Look: `Gemfile`, `config/initializers/`.
* **M2 Uptime monitoring** watches `/up` from outside. NEEDS NIK.
* **M3 Logs are kept** somewhere other than the container (Kamal's `logs` alias only tails the
  running container).
* **M4 The deployed version is visible.** `VERSION` and the build info shown in the footer.
  Look: `VERSION`, `config/build_info.yml`, `BuildInfoService`.

## After the deploy

Run once, by Nik, after the first deploy. A readiness report lists them in the runbook rather than
giving them a status.

* **A1** The admin signs in at the real domain; no test persona exists (`User.count` is 1).
* **A2** `/up` answers, and a background job runs (a purge job's next run is scheduled).
* **A3** Reference data loaded with `bin/rails reference:load`, following the `data-import` skill
  (backup, dry run, verifier, Nik's OK per block). See `docs/reference-data/README.md`.
* **A4** User Guide pages loaded: `bin/rails guide_pages:load[<folder>]` for every folder under
  `docs/user-guide/` (`story`, `chronicle`, `cookbook`, `occasions`, `dossier`, `system_admin`, and any app's
  folder as it gets one), then `bin/rails guide_pages:retire`, which deletes the pages listed in
  `docs/user-guide/retired.yml`. Both are safe to re-run: pages match on title, and retiring skips
  pages that are already gone.
* **A5** The first backup runs, and a restore from it is tested (B4).
* **A6** `VERSION` starts incrementing with each deploy from now on.

---

# NOTES (Nik)

*Kept from the first version of this page (2026-09 to 2026-12), corrected where things changed.*

* `Dockerfile` and Kamal are unused so far; `BuildInfoService` was built deploy-mechanism-agnostic
  because of that.
* Storage: `config/storage.yml`'s S3 block is commented out, so Active Storage (profile images,
  blog and event images, organisation logos) uses the local disk. That's fine on Kamal's
  persistent volume but is a single point of failure until B2 is done.
* Reference data: `docs/reference-data/` is the master list of reference and taxonomy data that
  must exist in production (Event Types, Blog Categories, Social Media Platforms with their logo
  files, one CSV per type, grouped by app). It supersedes the old Chronicle Categories test-data
  doc for this purpose. The open question of a manual runbook versus a bulk importer was settled
  by `reference:load` (step 3d, rehearsed 2026-12-16). `BlogCategory` and `EventType` have no
  creator column, so "authored by the System Admin" is a convention, not something the schema
  stores.
* Seeds: until PR #171 (2026-12-17) `db/seeds.rb` created the whole persona cast and the franchise
  data in every environment, and `bin/docker-entrypoint`'s `db:prepare` would have run it on the
  first production start. S1 is the check that this stays fixed.
* Sign-up: **done in the repo** (2026-12-22/23, PRs #194, #196-#198 and the Block 5 PR; plan:
  `BergstromDomain_Feature_Sign_Up_Verification.md`). Only active users sign in (S5); sign-up sends
  a verification email, with resend and Approve only for verified users (S6); production mail goes
  through Postmark with links to `https://bergstromdomain.com` (E1, E2) and the no-reply sender
  (E3's repo side). Still Nik's, per the plan's Block 5 runbook: the Postmark account and its
  approval, the DNS records (E3), the `postmark.api_token` production credential (S11), and the PVT.
  The User Guide's Chapter 2 and Sam's page are updated and their screenshots re-taken.
* The approval queue: sign-up creates `pending` users and `SystemAdmin::` approves them. Whoever
  holds the production system admin account must actually review that queue.
* `VERSION` is pinned at `1.0.0` and starts incrementing after the first production deploy.
* The repo is public. Before go-live, listing open security gaps here and in the readiness reports
  is acceptable, because there's no site to attack. After go-live, unfixed security findings stay
  out of the repo.
