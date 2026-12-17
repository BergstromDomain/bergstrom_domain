# Deployment readiness: 2026-12-17

* **Assessed:** `feature/claude-deploy-readiness` at `edbcf04` (4 commits ahead of origin/main `878ba51`;
  those 4 commits change only `.claude/` and `docs/`, so the app code assessed is the code on `main`), by Claude, report only
* **Checklist:** docs/context-prompts/active/BergstromDomain_Deployment_Readiness.md
* **Result:** 8 READY · 15 BLOCKED · 11 NEEDS NIK · 1 NOT CHECKED (of 35 items) · 7 found outside the checklist

Commands run in this run: `bin/brakeman --no-pager -i config/brakeman.ignore`, `bundle exec bundler-audit check --update`,
`bin/importmap-audit`, `bundle exec rspec spec/db/seeds_spec.rb`, and `bin/rails runner` in **development** to list the
credentials' key names (not values). Nothing was run against production, nothing was fixed.

## Blocking go-live

- **S2 HTTPS only**: `config/environments/production.rb:28` `# config.assume_ssl = true` and `:31` `# config.force_ssl = true`
  are commented out, so production serves plain HTTP and the session cookie (`authentication.rb:96`, no `secure:`) is not
  marked secure. Fix: uncomment both, plus the `/up` exclusion at `:34`.
- **S3 Host names**: `production.rb:83-89` `config.hosts` and `host_authorization` are commented out, so no DNS rebinding
  protection. Fix: `config.hosts = ["bergstromdomain.com", "www.bergstromdomain.com"]` (whatever the domain will answer to)
  and the `/up` exclusion.
- **S5 Sign-in respects user status**: `sessions_controller.rb:10-12` signs in anyone `User.authenticate_by` accepts;
  `authentication.rb:30-36` restores a session without checking status; `SystemAdmin::UsersController#suspend`
  (`system_admin/users_controller.rb:30-34`) leaves the user's sessions alive. Pat Pending and Sue Suspended get full
  signed-in rights. Fix (`Main: fix:`, spec-first as Pat and Sue): refuse non-active users at sign-in and on session
  restore, destroy sessions on suspend.
- **S6 Sign-up verification email**: `registrations_controller.rb:42` `# TODO: send verification email via UserMailer (Post #19)`;
  `app/mailers/user_mailer.rb` has only `approved`, `rejected`, `suspended`. Fix: the sign-up feature
  (`BergstromDomain_Feature_Sign_Up.md`), then rewrite User Guide chapter 2.
- **S7 No privacy leaks**: open leaks in Occasions, confirmed in the code today: `app/views/events/show.html.erb:57-59`
  lists every `@event.people` with links, no `can_read?`; `app/views/people/show.html.erb:69` lists every `@person.events`;
  `app/views/events/_form.html.erb:31` picker is `Person.order(:last_name, :first_name)` (every user's restricted people).
  Still open in `Occasions_ToDos.md:11` and `:17` and `permission-audit-2026-12.md` O1–O7. Fix: the `Event_Tracker: fix:`
  to-dos O1–O7 in the permission audit.
- **S10 Security headers**: `config/initializers/content_security_policy.rb:7-29` is entirely commented out, so no CSP.
  Fix: enable a policy (with nonces for importmap) and check Quill, Stimulus and the PDF templates still work.
- **D2 Every production database configured**: `config/database.yml:91-95` has one flat `production:` entry, but
  production names three more connections: `production.rb:54` `connects_to = { database: { writing: :queue } }`,
  `config/cache.yml:15` `database: cache`, `config/cable.yml:15` `writing: cable`. Solid Queue, Solid Cache (also used by
  `rate_limit` in `sessions_controller.rb:4`) and Solid Cable have no database. Fix: make `production:` multi-database
  (`primary`, `cache`, `queue`, `cable` with `migrations_paths: db/cache_migrate` etc., schemas from `db/*_schema.rb`).
- **D3 App reaches its database from the container**: `database.yml:24` `host: localhost` (inside the container that's
  the container itself); `:23`/`:95` read `ENV["DB_PASSWORD"]`, but `config/deploy.yml:41-42` passes only
  `RAILS_MASTER_KEY` and `.kamal/secrets:20` defines only that; `DB_HOST` is commented at `deploy.yml:56`; no database
  accessory (`deploy.yml:97-119` is a commented MySQL example). Fix: `host: <%= ENV["DB_HOST"] %>` in production,
  `DB_HOST` in `env.clear`, `DB_PASSWORD` in `env.secret` and `.kamal/secrets`, plus a PostgreSQL accessory (or managed
  database, see outside finding 3).
- **I6 Background jobs**: in-Puma Solid Queue is set (`deploy.yml:46` `SOLID_QUEUE_IN_PUMA: true`, `config/puma.rb:38`)
  and `config/recurring.yml:12-39` schedules all 6 purge jobs in `app/jobs/`, but the `queue` database doesn't exist (D2),
  so neither jobs nor `deliver_later` emails can run. Fix: D2.
- **I8 Deploy pipeline**: `.github/workflows/` holds only `ci.yml` and `commit-lint.yml`; no deploy workflow or
  environment approval. Decided 2026-12-17, not built. Fix: a deploy workflow after CI on `main`, behind a GitHub
  environment with Nik as required reviewer.
- **E2 Links in emails**: `production.rb:61` `default_url_options = { host: "example.com" }`; password-reset links would
  point at example.com. Fix: `host: "bergstromdomain.com", protocol: "https"`.
- **B1 Nightly database backup**: decided, not built: `git grep -i "pg_dump\|backup"` over `bin/ lib/ config/ .kamal/
  .github/` finds nothing; no cron or backup accessory in `deploy.yml`. Fix: a backup script or accessory (pg_dump -Fc,
  encrypted, copied off the server, 30-day retention).
- **B3 Backup before a deploy with a migration**: only `.kamal/hooks/pre-deploy.sample` exists (a `.sample` never runs);
  no deploy workflow (I8). Fix: a `pre-deploy` hook or a workflow step that runs the B1 backup when `db/migrate` changed.
- **M3 Logs kept off the container**: `production.rb:38` logs to STDOUT only; `deploy.yml` has no `logging:` section, so
  logs go with the container on each redeploy. Fix: a Kamal `logging:` driver (journald, or a log service once chosen).
- **M4 Deployed version visible**: `config/build_info.yml` is git-ignored (`.gitignore`) and only written by
  `bin/rails build_info:generate`, which needs git (`lib/tasks/build_info.rake:9`); the `Dockerfile` never runs it,
  `.dockerignore:4` drops `.git`, and the final stage has no git (`Dockerfile:19`). `BuildInfoService#capture_git`
  (`build_info_service.rb:49-53`) then returns nil, so the footer shows the version from `VERSION` but "unknown" SHA and
  build date. Fix: pass the SHA as a build arg (Kamal knows it) and write `build_info.yml` in the build stage.

## Waiting on Nik

- **S4 Secrets**: there is only `config/credentials.yml.enc` (no `config/credentials/production.yml.enc`), holding
  `secret_key_base`, `admin_email`, `admin_password` (key names listed in development, values not read). So production
  would share development's `secret_key_base` and admin password. Decide: a production credentials file with its own
  key and admin password (recommended), and add mail keys once E1 is chosen. To make READY: the key names in production's
  credentials, and that the master key is in your password manager, not only on your laptop.
- **I1 Server**: `deploy.yml:10` `- 192.168.0.1` placeholder. Choose hosting.
- **I2 Registry**: `deploy.yml:30` `server: localhost:5555`, `:33` `# username: your-user`, password commented. Choose the
  registry; then username, `KAMAL_REGISTRY_PASSWORD` in `.kamal/secrets`, and `image:` as `<user>/bergstrom_domain`.
- **I3 Domain and proxy**: `deploy.yml:23-25` `# proxy: ssl: true host: app.example.com` commented. Decide Kamal proxy
  with Let's Encrypt or Cloudflare in front; then uncomment with `host: bergstromdomain.com` (and S2).
- **I4 DNS**: to make READY, `dig +short bergstromdomain.com` (and `www`) returns the server's IP.
- **E1 Email provider**: `production.rb:64-70` smtp settings commented, no `delivery_method`. Choose a provider; then
  settings and credentials (`smtp: user_name/password`).
- **E3 Sender and SPF/DKIM**: `app/mailers/application_mailer.rb:2` `default from: "from@example.com"`. Decide the sender
  (e.g. `no-reply@bergstromdomain.com`); SPF/DKIM records at the provider. To make READY: `dig +short TXT
  bergstromdomain.com` showing SPF and the provider's DKIM record.
- **B2 Uploaded files backed up**: nothing in the repo backs up the `bergstrom_domain_storage` volume; where uploads live
  (Kamal volume or S3/R2) is still to decide. Decide, then build it with B1.
- **B4 Restore tested**: no record of a restore from a production backup (the 2026-12-16 rehearsal restored nothing and
  used a rehearsal database). To make READY: the date, which backup, the scratch database, what was compared.
- **M1 Error tracking**: nothing in `Gemfile` or `config/initializers/` (no Sentry/Honeybadger/AppSignal, no
  `Rails.error.subscribe`). Choose a service.
- **M2 Uptime monitoring**: outside the repo. To make READY: the monitor's name and that it checks
  `https://bergstromdomain.com/up`.
- **Also yours**: hosting choice decides where PostgreSQL runs (outside finding 3); whether development content goes to
  production; how your Dossier gets there (outside finding 4); the uncommitted `blog_categories.csv` edit (outside finding 6).

## All items

### Security
| ID | Item | Status | Evidence | Fix / next step |
|---|---|---|---|---|
| S1 | No test accounts in production | READY | `bin/docker-entrypoint:4-5` runs `db:prepare` on server start; `db/seeds.rb:16` loads `db/seeds/admin.rb` then `:23` `return if Rails.env.production?` before any persona (`password123` at `:48`); `admin.rb:14-25` refuses missing/short/non-text password; `bundle exec rspec spec/db/seeds_spec.rb` 9 examples, 0 failures (this run) | Open to-do (not blocking): `BergstromDomain_ToDo.md:102`, no spec proves dev seeding still runs past line 23 |
| S2 | HTTPS only | BLOCKED | `production.rb:28` `# config.assume_ssl = true`, `:31` `# config.force_ssl = true`, `:34` exclusion commented | Uncomment all three |
| S3 | Host names | BLOCKED | `production.rb:83-89` `config.hosts` / `host_authorization` commented | Set hosts, exclude `/up` |
| S4 | Secrets | NEEDS NIK | Only `config/credentials.yml.enc` tracked; keys `secret_key_base, admin_email, admin_password`; no smtp/storage keys; `.kamal/secrets:20` `RAILS_MASTER_KEY=$(cat config/master.key)`, `deploy.yml:42`; `git ls-files` has no `*.key`/`.env`; `git grep` for hard-coded secrets found only the eval fixture and the dev persona password after `seeds.rb:23` | Production credentials file; values and mail keys are yours |
| S5 | Sign-in respects user status | BLOCKED | `sessions_controller.rb:10-12`; `authentication.rb:30-36`, `:93-97`; `system_admin/users_controller.rb:30-34`; `user.rb` has the `status` enum (`:31`) but nothing reads it at sign-in | Refuse non-active at sign-in and restore; end sessions on suspend |
| S6 | Sign-up sends verification email | BLOCKED | `registrations_controller.rb:42` TODO; no verification mailer in `app/mailers/user_mailer.rb` | Sign-up feature |
| S7 | No privacy leaks | BLOCKED | `events/show.html.erb:57-59`, `people/show.html.erb:69`, `events/_form.html.erb:31` (read today); open in `Occasions_ToDos.md:11,17`; `permission-audit-2026-12.md` O1–O8 (0 BLOCKING by action guards, but view leaks open) | Occasions O1–O7 fixes |
| S8 | Scanners green | READY | This run, on code identical to `main`: brakeman "Security Warnings: 0" (1 ignored); bundler-audit "No vulnerabilities found" (advisory db updated 2026-12-16); importmap-audit "No unexpected JavaScript dependency vulnerabilities found" | Note: 3 reviewed ignores remain, incl. lodash-es **high** (GHSA-r5fr-rjxr-66jc); re-review before go-live |
| S9 | Dev tools out of production | READY | `config/application.rb:7` `Bundler.require(*Rails.groups)`; Bullet, faker, capybara etc. only in `Gemfile:54-87` dev/test groups; Bullet configured only in `development.rb:80-92`; no env-specific routes in `config/routes.rb`; evidence storyboards excluded (`.dockerignore:54`), `docs/private/` excluded (`:57`) | See outside finding 5 (test gems still installed in the image) |
| S10 | Security headers | BLOCKED | `content_security_policy.rb:7-29` all commented; `filter_parameter_logging.rb:5-7` filters `passw, email, secret, token, _key, …` (fine) | Enable a CSP |

### Data
| ID | Item | Status | Evidence | Fix / next step |
|---|---|---|---|---|
| D1 | New database gets the right schema | READY | `bin/docker-entrypoint:5` `db:prepare`; `config/application.rb:27` `schema_format = :sql`; `db/structure.sql:4662-4663` newest version `20261119120000` = newest file in `db/migrate/`; 88 versions in structure.sql, 88 migration files; `Dockerfile:19` installs `postgresql-client` (psql loads structure.sql) | Needs PostgreSQL with ICU for `structure.sql:16` `CREATE COLLATION public.swedish (provider = icu …)` (outside finding 3) |
| D2 | Every production database configured | BLOCKED | `database.yml:91-95` single entry vs `production.rb:54` `:queue`, `cache.yml:15` `cache`, `cable.yml:15` `cable` | Multi-database `production:` |
| D3 | Database reachable from the container | BLOCKED | `database.yml:24` `host: localhost`; `DB_PASSWORD` not in `deploy.yml:40-46` nor `.kamal/secrets`; `deploy.yml:56` `# DB_HOST`; no accessory | `DB_HOST`/`DB_PASSWORD` through deploy.yml and secrets; a PostgreSQL accessory or managed DB |
| D4 | Reference data ready to load | READY | `docs/reference-data/` holds 11 CSVs + `occasions/logos/`; `ReferenceDataLoader` sources at `app/services/reference_data_loader.rb:39-54` cover all 11; `docs/test-results/reference-load-2026-12-16.md`: 108 rows created, re-run 108 skips, verifier BLOCKING none, from git HEAD; nothing open contradicts it | Uncommitted `blog_categories.csv` edit (outside finding 6); Skills/Organisations aren't in this folder (outside finding 4) |
| D5 | User Guide pages ready to load | READY | `lib/tasks/guide_pages.rake:5` `load[app]`, `:15` `retire`; specs `spec/services/guide_page_loader_spec.rb`, `guide_page_retirer_spec.rb` exist (not run); all files tracked: chronicle 6 md/8 png, cookbook 5/10, dossier 8/15, occasions 7/11, story 5/56, system_admin 1/7, 0 untracked; `docs/` not in `.dockerignore`; images served from the image by `guide_images_controller.rb:14` | Chapter 2 (`story/02_gary_signs_up.md`) must be rewritten after S5/S6 |
| D6 | Migrations from the 2nd deploy on | READY | `.claude/skills/database-changes/SKILL.md:61` two-deploy rule; `.claude/agents/migration-reviewer.md`; `.claude/skills/ship-block/SKILL.md:111` runs it when `db/migrate`/`structure.sql` change | — |

### Infrastructure
| ID | Item | Status | Evidence | Fix / next step |
|---|---|---|---|---|
| I1 | A real server | NEEDS NIK | `deploy.yml:10` `- 192.168.0.1` | Choose hosting |
| I2 | A real registry | NEEDS NIK | `deploy.yml:5` `image: bergstrom_domain`, `:30` `localhost:5555`, `:33-37` commented | Choose registry, add credentials |
| I3 | Domain and proxy | NEEDS NIK | `deploy.yml:23-25` proxy commented | Choose Kamal proxy+LE or Cloudflare |
| I4 | DNS | NEEDS NIK | Not visible from the repo | `dig +short bergstromdomain.com` = server IP |
| I5 | Image builds and starts | NOT CHECKED | No CI job yet (DECISIONS: January). Not built here: it can't start until D2/D3 are fixed, and building is long. Expected to fail at start on the missing `queue` connection | After D2/D3: `docker build -t bd-check .` then run against an empty PostgreSQL and `curl -fsS localhost/up` (the January CI job) |
| I6 | Background jobs run | BLOCKED | `deploy.yml:46`, `puma.rb:38`, `recurring.yml:12-39` (6 purge jobs = 6 in `app/jobs/`), but no `queue` database (D2) | Fix D2 |
| I7 | Persistent storage | READY | `production.rb:25` `active_storage.service = :local`; `storage.yml:5-7` root `storage`; `deploy.yml:71-72` `bergstrom_domain_storage:/rails/storage`; `Dockerfile:70` copies `/rails` owned by `rails` | Backup is B2 |
| I8 | Deploy pipeline | BLOCKED | `.github/workflows/` = `ci.yml`, `commit-lint.yml` only | Build the deploy workflow with approval |

### Email
| ID | Item | Status | Evidence | Fix / next step |
|---|---|---|---|---|
| E1 | Provider and settings | NEEDS NIK | `production.rb:64-70` smtp commented; no `delivery_method` | Choose provider |
| E2 | Links point to the real domain | BLOCKED | `production.rb:61` `host: "example.com"` | `bergstromdomain.com`, https |
| E3 | Sender and SPF/DKIM | NEEDS NIK | `application_mailer.rb:2` `from@example.com` | Choose sender; DNS records |

### Backup and restore
| ID | Item | Status | Evidence | Fix / next step |
|---|---|---|---|---|
| B1 | Nightly DB backup | BLOCKED | Decided, nothing in `bin/`, `lib/`, `config/`, `.kamal/`, `.github/` (`git grep -i "pg_dump\|backup"` empty); no accessory/cron in `deploy.yml` | Build it |
| B2 | Uploaded files backed up | NEEDS NIK | Nothing backs up the volume (`deploy.yml:71-72`); uploads location undecided | Decide, then build with B1 |
| B3 | Backup before a migrating deploy | BLOCKED | Only `.kamal/hooks/pre-deploy.sample`; no deploy workflow | `pre-deploy` hook or workflow step |
| B4 | Restore tested | NEEDS NIK | No record | Date, backup, what was checked |

### Monitoring
| ID | Item | Status | Evidence | Fix / next step |
|---|---|---|---|---|
| M1 | Error tracking | NEEDS NIK | No gem or `Rails.error.subscribe` in `Gemfile`, `config/`, `app/` | Choose a service |
| M2 | Uptime monitoring | NEEDS NIK | Outside the repo | Monitor on `/up` |
| M3 | Logs kept | BLOCKED | `production.rb:38` STDOUT only; no `logging:` in `deploy.yml` | Kamal `logging:` driver or log service |
| M4 | Deployed version visible | BLOCKED | `.gitignore` ignores `config/build_info.yml`; `Dockerfile` never runs `build_info:generate`; `.dockerignore:4`; no git in final stage (`Dockerfile:19`); `build_info_service.rb:26,30,49-53` falls back to git → nil; `VERSION` = `1.0.0` | Write build info at image build from a SHA build arg |

## Found outside the checklist

1. **PDF downloads need Chrome, and the image has none.** `app/services/pdf_rendering_service.rb:39`
   `Ferrum::Browser.new(headless: true)` (via `pdf_downloadable.rb:16`) backs every PDF route (`config/routes.rb:92,97,158,173,186`:
   blog posts, recipes, Dossier CV), but `Dockerfile:19` installs only `curl libjemalloc2 libvips postgresql-client`.
   Every PDF download would fail in production. Proposed item: **I9 Runtime binaries the app shells out to (Chrome for
   PDFs, libvips) are in the image**.
2. **Seven case-sensitive unique indexes under case-insensitive validations**, flagged "Before go-live, since production
   starts empty" in `BergstromDomain_ToDo.md:110`; confirmed e.g. `db/structure.sql:3040`
   `CREATE UNIQUE INDEX index_blog_categories_on_name … USING btree (name)`. Proposed item: **D7 Every uniqueness
   validation has a matching unique index (same case rule)**.
3. **No PostgreSQL server is defined.** `deploy.yml:97-119` is the generator's commented MySQL/Redis example; the schema
   needs PostgreSQL with ICU (`structure.sql:16`). Proposed STILL TO DECIDE entry and item: **I10 Where PostgreSQL runs
   (Kamal accessory with a volume, or managed), with ICU collations**.
4. **No route for Nik's Dossier into production.** The Dossier was imported into development from files outside the
   image (`docs/private/` is git-ignored and `.dockerignore:57`; organisation logos live there per
   `docs/reference-data/README.md`); Skill Categories, Skills and Organisations aren't in `docs/reference-data/`
   (the taxonomy is applied by `lib/tasks/dossier.rake:11-15` from `db/seeds/dossier/skill_taxonomy.yml`). Proposed item:
   **D8 How the Dossier (taxonomy, organisations and logos, Nik's content) reaches production, rehearsed with the data-import routine**.
5. **Test gems are installed in the production image.** `Dockerfile:27` `BUNDLE_WITHOUT="development"`, so the
   `:development, :test` and `:test` groups (capybara, selenium-webdriver, bullet, faker, factory_bot …) are installed,
   though not required. Proposed addition to **S9**: `BUNDLE_WITHOUT="development:test"`.
6. **An uncommitted edit won't ship.** `git status` shows ` M docs/reference-data/chronicle/blog_categories.csv`;
   Kamal builds from a clone of the committed HEAD, and the 2026-12-16 rehearsal used the committed version. Proposed
   addition to **D4**: `git status --short docs/reference-data` is empty on the deployed commit.
7. **Production would share development's secrets.** One credentials file for every environment (see S4), so
   `secret_key_base` and the admin password are the development ones, and anyone with the development master key can
   decrypt production's. Proposed addition to **S4**: production uses `config/credentials/production.yml.enc` with its
   own key.

**Added after the run (Claude, main session, 2026-12-17), not found by this run:**

8. **There's no `/up` route.** `config/routes.rb` has no `get "up" => "rails/health#show"` (`grep -n '"up"\|health'
   config/routes.rb` finds nothing), but `production.rb:44` silences `/up`, the S2/S3 fixes exclude it, and Kamal's
   proxy checks `/up` before it switches traffic, so the first deploy would never become healthy. This run took the
   route for granted (S2, S3, I5, M2 and the runbook all use it). An eval run of the same skill found it. Proposed item:
   **I9 The health check answers**: `/up` routed to `rails/health#show`, with a request spec. The skill now checks it.

## Runbook for Nik

(Claude prepared this and ran none of it. Don't start it until every BLOCKED item above is fixed and merged, `main`'s CI
is green, and I1–I4, E1, E3 are decided and configured.)

1. **Before the deploy**
   - First deploy: there is nothing to back up yet. Make sure the working tree is clean
     (`git status --short` empty, the `blog_categories.csv` edit committed or discarded) and you are on `main` at the
     commit CI passed.
   - From the second deploy on (always when `db/migrate/` changed), back up the database and the uploads, encrypt them,
     and copy them off the server. Until B1/B3 are built, by hand (adjust the host to where PostgreSQL runs):
     ```bash
     pg_dump -Fc -h <db-host> -U bergstrom bergstromdomain_production > bd-$(date +%Y%m%dT%H%M).dump
     pg_restore --list bd-<stamp>.dump | head          # check: lists tables, no error
     # on the server:
     docker run --rm -v bergstrom_domain_storage:/data -v "$PWD":/backup alpine \
       tar czf /backup/storage-$(date +%Y%m%dT%H%M).tgz -C /data .
     # encrypt both (age/gpg) and copy them off the server
     ```
2. **Deploy**
   - Once I8 exists: approve the deploy job in GitHub Actions for the `main` run.
   - Until then, the first time `bin/kamal setup`, later `bin/kamal deploy`. Check: the command ends without error and
     `bin/kamal app details` shows the new version running.
3. **After the deploy** (first deploy only, A1–A6)
   - **A1** `bin/kamal app exec --reuse "bin/rails runner 'p User.count; p User.pluck(:email_address, :role, :status)'"`:
     expect `1` and your admin as `system_admin`/`active`. Then sign in at `https://bergstromdomain.com/session/new`.
   - **A2** `curl -fsS https://bergstromdomain.com/up` answers 200, and `curl -sI http://bergstromdomain.com/` redirects
     to https. Jobs: `bin/kamal app exec --reuse "bin/rails runner 'p SolidQueue::RecurringTask.pluck(:key); p SolidQueue::Process.pluck(:kind)'"`
     lists the 7 recurring tasks and a Supervisor/Worker/Dispatcher/Scheduler.
   - **A3** Reference data through the data-import routine (backup, dry run, verifier, your OK per app), e.g.
     `bin/kamal app exec --reuse "bash -c 'DRY_RUN=1 OUT=tmp/imports/prod-ref/plan.json bin/rails \"reference:load[all,<admin email>]\"'"`,
     then per app without `DRY_RUN` (`OUT=tmp/imports/prod-ref/log.json`). Check: 108 creates in the plan, 0 refusals.
   - **A4** User Guide: `bin/kamal app exec --reuse "bin/rails guide_pages:load[story]"`, then the same for `chronicle`,
     `cookbook`, `occasions`, `dossier`, `system_admin`, then `bin/kamal app exec --reuse "bin/rails guide_pages:retire"`.
     Check: each prints Created (n); retire prints Removed/Already gone with no error.
   - **A5** Run the first backup (step 1), then restore it into a scratch database
     (`createdb bd_restore_test && pg_restore -d bd_restore_test bd-<stamp>.dump && psql -d bd_restore_test -c "select count(*) from users"`)
     and record the date, backup and counts (B4).
   - **A6** Bump `VERSION` from `1.0.0` with the next deploy, and check the footer shows the deployed version and SHA (M4).
