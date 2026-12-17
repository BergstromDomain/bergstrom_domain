# Deployment readiness: 2026-12-17

* **Assessed:** feature/claude-deploy-readiness at 5b20eea (origin/main is behind it: the branch is
  PR C, not merged yet; origin/main has nothing the branch lacks), by Claude, report only. Second
  run of the day; replaces the first (a7f2a2f), which is in git history.
* **Checklist:** docs/context-prompts/active/BergstromDomain_Deployment_Readiness.md
* **Result:** 8 READY · 15 BLOCKED · 12 NEEDS NIK · 0 NOT CHECKED (of 35 items) · 5 found outside the checklist

**Not ready to go live.** By reading alone, the production container would not pass Kamal's health
check (no `/up` route) and would fail on its first cache write or job (the cache, queue and cable
databases aren't configured). Sign-in ignores user status and two Occasions privacy leaks are open.

## Blocking go-live
- **S2 HTTPS only**: `config/environments/production.rb:28` `# config.assume_ssl = true` and `:31` `# config.force_ssl = true` are commented out. Fix: turn both on, plus `:34` `ssl_options` excluding `/up`.
- **S3 Host names**: `config/environments/production.rb:83-89` `config.hosts` and `host_authorization` are commented out. Fix: `config.hosts = ["bergstromdomain.com", "www.bergstromdomain.com"]` and exclude `/up`.
- **S5 Sign-in respects user status**: `app/controllers/sessions_controller.rb:10-11` starts a session for any authenticated user; `app/controllers/concerns/authentication.rb:93-97` doesn't check `status` either. Pending and suspended users sign in. Fix: refuse non-active users in `create` (spec-first, Pat Pending and Sue Suspended).
- **S6 Sign-up verification email**: `app/controllers/registrations_controller.rb:20` `# TODO: send verification email via UserMailer`. Fix: send it (and needs E1 to be deliverable).
- **S7 No privacy leaks**: open findings `docs/context-prompts/active/Occasions_ToDos.md:11` and `:17`, confirmed in the code: `app/views/people/show.html.erb:53,69` lists `@person.events` whatever their visibility; `app/views/events/_form.html.erb:31` offers `Person.order(:last_name, :first_name)` (every person, including others' Restricted ones). Fix: scope both to what the viewer can see.
- **S10 Security headers**: `config/initializers/content_security_policy.rb` has no uncommented line, so no CSP is sent. (Log filtering is fine: `config/initializers/filter_parameter_logging.rb:6-7`.) Fix: enable a CSP that allows the importmap/Quill sources, and check it in a request spec.
- **D2 Every database production uses is configured**: `config/database.yml:91-95` defines only the primary production database, but `config/cache.yml:15` uses `database: cache`, `config/cable.yml:15` `writing: cable` and `config/environments/production.rb:54` `database: { writing: :queue }`. Fix: `production:` with `primary`, `cache`, `queue`, `cable` entries (with `migrations_paths`) and their schema files.
- **I5 The production image builds and starts**: not built in this run (January's CI job doesn't exist yet), but by reading it would not become healthy: `bin/rails routes -g rails_health_check` returns "No routes were found" (the route was removed in d547b95), so Kamal's proxy never sees `/up` answer; and D2 breaks the first cache write. Fix: restore `get "up" => "rails/health#show", as: :rails_health_check` with a request spec, and fix D2.
- **I6 Background jobs run**: `config/deploy.yml:46` `SOLID_QUEUE_IN_PUMA: true`, `config/puma.rb:38` the plugin, and `config/recurring.yml:12-39` the six purge jobs are in place, but the queue database they need doesn't exist (D2). Fix: D2.
- **I8 Deploy pipeline**: `.github/workflows/` has only `ci.yml` and `commit-lint.yml`; no deploy workflow. Decided (Nik, 2026-12-17), not built. Fix: a deploy workflow behind a GitHub environment that needs Nik's approval.
- **E2 Links in emails**: `config/environments/production.rb:61` `default_url_options = { host: "example.com" }`. Password-reset links would point at example.com. Fix: `{ host: "bergstromdomain.com", protocol: "https" }`.
- **B1 Nightly database backup**: decided, not built: no backup script, accessory or cron in the repo (`git grep pg_dump` outside docs and `.claude/` finds nothing; `config/deploy.yml:98-119` accessories all commented). Fix: a backup accessory or cron with encryption, off-server copy, 30-day retention.
- **B2 Uploaded files backed up**: same; the `bergstrom_domain_storage` volume (`config/deploy.yml:71-72`) has no backup. Fix: include the volume in B1's job.
- **B3 Backup before a deploy with a migration**: `.kamal/hooks/` holds only `*.sample` files (none runs) and there is no deploy workflow. Fix: a real `pre-deploy` hook or a workflow step.
- **M4 Deployed version visible**: `VERSION` is `1.0.0`, but `config/build_info.yml` is git-ignored (`.gitignore:40`), the `Dockerfile` never runs `build_info:generate`, `.git` is excluded (`.dockerignore:4`) and git isn't installed in the final image (`Dockerfile:19`). `BuildInfoService#git_sha`/`#build_date` return nil, so the footer shows no SHA or build date. Fix: pass the SHA as a build arg and write `build_info.yml` in the build stage.

## Waiting on Nik
- **S4 Secrets**: the structure is right: `config/master.key` git-ignored (`.gitignore:37`), `.kamal/secrets:20` reads it, `config/deploy.yml:42` passes `RAILS_MASTER_KEY`, no committed secret found. But there is only `config/credentials.yml.enc`, holding `admin_email`, `admin_password`, `secret_key_base` (key names read this run). Production would share development's `secret_key_base` and admin password. Decide: separate `config/credentials/production.yml.enc` (recommended); then show the key names it holds, including the mail keys from E1.
- **D3 Database reachable from the container**: `config/database.yml:24` `host: localhost` (the container itself); `DB_PASSWORD` (`:95`) isn't in `config/deploy.yml` `env` (`:40-46`) or `.kamal/secrets`; `DB_HOST` commented (`config/deploy.yml:56`). Waits on where PostgreSQL runs (accessory or managed). Then: `host: <%= ENV["DB_HOST"] %>` and both variables passed.
- **I1 Server**: `config/deploy.yml:10` `192.168.0.1` placeholder. Choose hosting.
- **I2 Registry**: `config/deploy.yml:30` `localhost:5555`, `:33` `your-user`. Choose a registry; add `KAMAL_REGISTRY_PASSWORD` to `.kamal/secrets`.
- **I3 Domain and proxy**: `config/deploy.yml:23-25` `proxy` commented, `app.example.com`. Decide Kamal SSL or Cloudflare; then `proxy: { ssl: true, host: bergstromdomain.com }` (or the Cloudflare equivalent).
- **I4 DNS**: evidence needed: `dig +short bergstromdomain.com` matching the server.
- **E1 Mail provider**: `config/environments/production.rb:64-70` `smtp_settings` commented, no `delivery_method`, no mail keys in credentials. Choose the provider.
- **E3 Sender and SPF/DKIM**: `app/mailers/application_mailer.rb:2` `default from: "from@example.com"`. Pick the sender address with the provider; evidence for DNS: the provider's domain-verification page showing SPF and DKIM verified.
- **B4 Restore tested**: no record. Evidence needed: date, which backup, what was checked after the restore.
- **M1 Error tracking**: nothing in `Gemfile` or `config/initializers/`. Choose a service.
- **M2 Uptime monitoring**: outside the repo. Evidence: the monitor watching `https://bergstromdomain.com/up` (needs I5's route first).
- **M3 Logs kept off the container**: `config/environments/production.rb:38` logs to STDOUT only; `config/deploy.yml` has no `logging:` driver. Choose where logs go (often the same service as M1/M2).

## All items
### Security
| ID | Item | Status | Evidence | Fix / next step |
|---|---|---|---|---|
| S1 | No test accounts | READY | `db/seeds.rb:16` loads `db/seeds/admin.rb`, `:23` `return if Rails.env.production?` before any persona; `db/seeds/admin.rb:14-25` refuses a missing or <12-char password; `bin/docker-entrypoint:4-5` runs `db:prepare` on server start; `spec/db/seeds_spec.rb` 9 examples, 0 failures (this run) | — |
| S2 | HTTPS only | BLOCKED | `production.rb:28,31,34` commented | Enable `assume_ssl`, `force_ssl`, `/up` exclusion |
| S3 | Host names | BLOCKED | `production.rb:83-89` commented | Set `config.hosts`, exclude `/up` |
| S4 | Secrets | NEEDS NIK | see above | Separate production credentials |
| S5 | Sign-in respects status | BLOCKED | `sessions_controller.rb:10-11`, `authentication.rb:93-97` | Refuse pending/suspended, spec-first |
| S6 | Sign-up verification email | BLOCKED | `registrations_controller.rb:20` TODO | Send the mail |
| S7 | No privacy leaks | BLOCKED | `Occasions_ToDos.md:11,17` open; `people/show.html.erb:53,69`; `events/_form.html.erb:31` | Scope to visible records |
| S8 | Scanners green | READY | This run: `bin/brakeman --no-pager -i config/brakeman.ignore` → 0 warnings (1 ignored); `bundle exec bundler-audit check --update` → advisory db updated 2026-12-16, "No vulnerabilities found"; `bin/importmap-audit` → "No unexpected JavaScript dependency vulnerabilities found" (3 reviewed ignores) | — |
| S9 | Dev tools out of production | READY | `Gemfile:54-73` Bullet etc. in `:development, :test`; `:80-87` test-only; `config/application.rb:7` `Bundler.require(*Rails.groups)` so they aren't loaded; `config/routes.rb` has no environment-conditional routes | See outside-the-checklist O4 (installed, not loaded) |
| S10 | Security headers | BLOCKED | CSP initializer fully commented; filtering ok (`filter_parameter_logging.rb:6-7`) | Enable CSP |

### Data
| ID | Item | Status | Evidence | Fix / next step |
|---|---|---|---|---|
| D1 | Right schema on a new database | READY | `bin/docker-entrypoint:5` `db:prepare`; newest migration `20261119120000` is `db/structure.sql:4663`; 88 migration files, 88 versions in structure.sql | — |
| D2 | Every production database configured | BLOCKED | `database.yml:91-95` vs `cache.yml:15`, `cable.yml:15`, `production.rb:54` | Add cache/queue/cable |
| D3 | Database reachable from the container | NEEDS NIK | `database.yml:24,95`; `deploy.yml:40-46,56` | Database host choice, then env |
| D4 | Reference data ready | READY | `docs/reference-data/` 11 CSVs (chronicle 1, cookbook 3, dossier 5, occasions 2 + logos); rehearsal `docs/test-results/reference-load-2026-12-16.md:52` F1/F2 fixed in PR A; open F3/F9 are MEDIUM tooling items; `docs/` is in the image (`.dockerignore` excludes only `docs/private/` and evidence) | See O5 (uncommitted CSV change) |
| D5 | User Guide ready | READY | `docs/user-guide/` story, chronicle, cookbook, occasions, dossier, system_admin + `retired.yml`; `lib/tasks/guide_pages.rake:5` load, `:15` retire | — |
| D6 | Later migrations reviewed | READY | `.claude/skills/database-changes/SKILL.md`; `.claude/skills/ship-block/SKILL.md:111` calls `migration-reviewer` for `db/migrate/` / `db/structure.sql`; reviewer run on two eval cases today | — |

### Infrastructure
| ID | Item | Status | Evidence | Fix / next step |
|---|---|---|---|---|
| I1 | Real server | NEEDS NIK | `deploy.yml:10` `192.168.0.1` | Hosting |
| I2 | Real registry | NEEDS NIK | `deploy.yml:30,33` | Registry |
| I3 | Domain and proxy | NEEDS NIK | `deploy.yml:23-25` commented | SSL decision |
| I4 | DNS | NEEDS NIK | not visible from repo | `dig +short bergstromdomain.com` |
| I5 | Image builds and starts | BLOCKED | no `/up` route (`bin/rails routes -g rails_health_check` empty); D2 | Restore route, fix D2; January CI job proves it |
| I6 | Background jobs | BLOCKED | `deploy.yml:46`, `puma.rb:38`, `recurring.yml:12-39` ok; queue database missing (D2) | D2 |
| I7 | Persistent storage | READY | `storage.yml:5-7` local root `Rails.root/storage`; `production.rb:25` `:local`; `deploy.yml:71-72` volume `bergstrom_domain_storage:/rails/storage` | Backup is B2 |
| I8 | Deploy pipeline | BLOCKED | `.github/workflows/`: `ci.yml`, `commit-lint.yml` only | Deploy workflow with approval |

### Email
| ID | Item | Status | Evidence | Fix / next step |
|---|---|---|---|---|
| E1 | Provider and settings | NEEDS NIK | `production.rb:64-70` commented; no mail credentials | Provider |
| E2 | Links point to real domain | BLOCKED | `production.rb:61` `example.com` | `bergstromdomain.com`, https |
| E3 | Sender, SPF/DKIM | NEEDS NIK | `application_mailer.rb:2` `from@example.com` | Sender + DNS records |

### Backup and restore
| ID | Item | Status | Evidence | Fix / next step |
|---|---|---|---|---|
| B1 | Nightly database backup | BLOCKED | decided, no script/accessory/cron | Build it |
| B2 | Uploads backed up | BLOCKED | volume `deploy.yml:71-72` not backed up | Include in B1 |
| B3 | Backup before migrating deploy | BLOCKED | `.kamal/hooks/*.sample` only | Real hook or workflow step |
| B4 | Restore tested | NEEDS NIK | no record | Restore test record |

### Monitoring
| ID | Item | Status | Evidence | Fix / next step |
|---|---|---|---|---|
| M1 | Error tracking | NEEDS NIK | nothing in `Gemfile`, `config/initializers/` | Service choice |
| M2 | Uptime monitoring | NEEDS NIK | outside repo | Monitor on `/up` |
| M3 | Logs kept | NEEDS NIK | `production.rb:38` STDOUT only; no `logging:` in `deploy.yml` | Log destination |
| M4 | Version visible | BLOCKED | `.gitignore:40`, `.dockerignore:4`, `Dockerfile:19` (no git), no `build_info:generate` in `Dockerfile` | Generate build info in the build stage |

## Found outside the checklist
- **O1 PDF export can't run in the image.** `app/services/pdf_rendering_service.rb:39` starts `Ferrum::Browser.new(headless: true)` (headless Chrome), used by `app/controllers/concerns/pdf_downloadable.rb:16` (CV and other PDF downloads), but `Dockerfile:19` installs only `curl libjemalloc2 libvips postgresql-client`. Every PDF download would error in production. Proposed item: **I9 Runtime tools the app shells out to (Chromium for PDFs, libvips) are installed by the Dockerfile.**
- **O2 Production shares development's credentials.** Only `config/credentials.yml.enc` exists (no `config/credentials/production.yml.enc`), so production would use the same `secret_key_base` and admin password as every development checkout. Proposed item: **S11 Production has its own credentials file and key.**
- **O3 Case-sensitive unique indexes behind case-insensitive validations** on seven tables (`docs/context-prompts/active/BergstromDomain_ToDo.md:110`), which itself says "before go-live, since production starts empty". Proposed item: **D7 Every uniqueness validation has a matching unique index (same case rule).**
- **O4 The image installs test gems.** `Dockerfile:27` `BUNDLE_WITHOUT="development"`, so the `:test` and `:development, :test` groups (Capybara, Selenium, Bullet, pry, debug…) are installed though not loaded. Fix: `BUNDLE_WITHOUT="development:test"`. Proposed: extend **S9** with "and aren't installed in the image".
- **O5 Uncommitted reference-data change.** `git diff --stat` shows `docs/reference-data/chronicle/blog_categories.csv` modified in the working tree; the image and `reference:load` in production only see committed files. Commit or drop it before the build. Proposed: add to **D4** "and `git status docs/reference-data` is clean".

## Runbook for Nik
(Claude prepared this and ran none of it. Only usable once the BLOCKED and NEEDS NIK items above are closed.)
1. **Before the deploy:** first deploy, so there is no production data to back up yet. From the second deploy on: the B1 backup of the production database and the B2 copy of the `bergstrom_domain_storage` volume, encrypted, off the server, and confirm the file exists and its size is non-zero before going on.
2. **Deploy:** once I8 exists, approve the GitHub Actions deployment for the merge commit on `main`. Until then: `bin/kamal setup` the first time, `bin/kamal deploy` after. Check: the command ends without errors and `bin/kamal app details` shows the new version running.
3. **After the deploy:**
   - **A1** `bin/kamal app exec --reuse "bin/rails runner 'puts User.count; puts User.pluck(:email_address, :role, :status).inspect'"` → `1` and only the admin, `system_admin`, `active`. Then sign in at `https://bergstromdomain.com`.
   - **A2** `curl -fsS https://bergstromdomain.com/up` → 200; `bin/kamal app exec --reuse "bin/rails runner 'puts SolidQueue::RecurringTask.pluck(:key).inspect'"` lists the six purge jobs and `clear_solid_queue_finished_jobs`.
   - **A3** Reference data through the data-import routine (backup, dry run, verifier, your OK per block), with `bin/rails reference:load` as in `docs/reference-data/README.md`.
   - **A4** `bin/rails guide_pages:load[story]`, then `[chronicle]`, `[cookbook]`, `[occasions]`, `[dossier]`, `[system_admin]`, then `bin/rails guide_pages:retire` (each via `bin/kamal app exec --reuse "…"`). Check the User Guide's table of contents shows every chapter.
   - **A5** Run the first backup and test a restore from it into a scratch database; record the date, the backup and what you checked (closes B4).
   - **A6** From now on bump `VERSION` with each deploy, and check the footer shows the new version and SHA (after M4).
