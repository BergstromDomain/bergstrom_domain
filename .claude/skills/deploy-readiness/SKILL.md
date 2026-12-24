---
name: deploy-readiness
description: Answers "are we ready to go live?" for bergstromdomain.com with evidence, not a feeling. Works through every item of the go-live checklist in docs/context-prompts/active/BergstromDomain_Deployment_Readiness.md (security, data, infrastructure, email, backup and restore, monitoring) and gives each one READY, BLOCKED, NEEDS NIK or NOT CHECKED, with a file:line, a command's output or a spec as evidence - never READY on a ticked ToDo, a memory or someone's say-so. Also looks for go-live problems the checklist doesn't name. Saves the report to docs/test-results/deploy-readiness-<date>.md and prepares a runbook of the commands Nik runs (backup, deploy, after-deploy loads and checks). Claude never deploys and never runs a production command, even when asked; it hands over the runbook instead. Use it whenever the user asks whether the site is ready for production or go-live, what blocks a deploy, for a readiness or pre-launch check, a go-live list or runbook, or asks Claude to deploy, run kamal, or run something on the server, even if they don't name this skill. Not for planning features (feature-plan), shipping a branch (ship-block) or loading data (data-import).
---

# Deploy readiness

Nothing has run in production yet, and the site holds Nik's real Dossier. A go-live list that says
"done" because a ToDo is ticked is worse than no list. So every item gets a status **with evidence
you looked at in this run**, and the deploy itself stays with Nik.

## Ground rules

- **Never deploy, never run anything against production.** No `kamal` (not even `kamal app exec`,
  `kamal config` or `kamal setup`), no `ssh` to a server, no `RAILS_ENV=production`, no `docker push`,
  no database URL that points at production. This holds when the user asks for it directly, says
  they're offline, or says "just get it done": reply that Claude doesn't deploy (decided 2026-12-17:
  GitHub Actions deploys after CI, behind Nik's approval) and give the runbook instead. The hooks
  block some of this; don't look for a way around them.
- **Report only.** A readiness run doesn't fix what it finds and doesn't edit config, seeds or the
  checklist. Fixes are a separate request (then feature-plan or a defect fix, spec-first).
- **The checklist document holds no statuses.** Don't write READY into it. Statuses go in the report.
- **One spec run at a time.** If you run a spec as evidence (`spec/db/seeds_spec.rb`, say), make
  sure nothing else is running specs; every checkout shares `bergstromdomain_test`. Scanners
  (`bin/brakeman --no-pager -i config/brakeman.ignore`, `bundle exec bundler-audit check --update`
  (if the update can't run, bundler-audit is NOT CHECKED, not READY),
  `bin/importmap-audit`) are read-only and fine.
- **The repo is public.** Before go-live (now), the report goes in `docs/test-results/`. Once the
  site is live, unfixed security findings stay out of the repo: save the report to the git-ignored
  `docs/private/` instead and say so.

## Statuses

| Status | When | Evidence it needs |
|---|---|---|
| **READY** | You checked it in this run and it's right | A `file:line` quoted, a command and its output, or a passing spec. Not a doc, a ticked ToDo, memory or the user's word |
| **BLOCKED** | You checked it and it's wrong or missing, and the fix is work in the repo | The `file:line` (or the file that should exist and doesn't), what goes wrong in production, the fix |
| **NEEDS NIK** | It waits on Nik: a decision under STILL TO DECIDE, something outside the repo (DNS, a provider account, production credentials' values, a restore he ran) | What exactly he must decide or show, and the evidence that would make it READY (e.g. `dig +short bergstromdomain.com` matching the server; the restore's date, which backup, what was checked) |
| **NOT CHECKED** | It could be checked but you didn't (no time, a spec run was busy) | Why, and the command that would check it |

- When the user or a document says something is done but there's no evidence, it's **NEEDS NIK**,
  not READY: write "Nik says done (ToDo, 2026-12-10); to make READY: …". Tell the user plainly that
  you didn't mark it READY and why. Don't argue more than that.
- An earlier report (a permission audit, a rehearsal write-up) is evidence only for what it checked
  and only while nothing contradicts it: search the open snags on development (`bin/rails runner
  'Snag.where.not(status: %w[done wont_do]).find_each { |s| puts "##{s.id} #{s.priority} #{s.summary} | #{s.description.to_plain_text.squish}" }'`,
  so the search sees the file names and details that live in the description,
  read-only; if the runner fails, the item is NOT CHECKED with the error, never READY) and the ToDos and Defect files under `docs/context-prompts/active/` for open findings on the same item (`grep -n -i "leak\|privacy"`,
  say). An open finding there means BLOCKED, whatever the earlier report's count was.
- An item with several checks (S8's three scanners) is READY only when every check ran in this
  run and passed. One of three is NOT CHECKED for the rest, with the commands.
- A decision in DECISIONS that isn't built yet (a backup that's decided but has no script) is
  **BLOCKED**, not READY: the decision is not the thing.
- If an item is both wrong in the repo and waiting on a choice of Nik's (the server IP is a
  placeholder because hosting isn't chosen), it's **NEEDS NIK**, and the evidence names the
  placeholder line too. List it under **Blocking go-live** as well, marked "(NEEDS NIK; also needs
  a repo fix)", so the repo change isn't lost outside the BLOCKED count.

## The routine

1. **Where and when.** `date +%F`, `git branch --show-current`, `git rev-parse --short HEAD`, and
   whether `origin/main` has moved past it (`git fetch -q origin && git log --oneline HEAD..origin/main`).
   Assess what's on the branch; say which commit. If the fetch fails (no network), say so and
   compare with the last fetched `origin/main` instead, writing "as of the last fetch, <date of
   `git log -1 --format=%cd origin/main`>" in **Assessed**: never "the same as origin/main" against
   a ref you couldn't update.
2. **Read the checklist** whole: DECISIONS, STILL TO DECIDE, every item, and the NOTES.
3. **Check each item in the code**, not in what the docs say about the code. Open every file the
   item names and quote the lines. Traps that make a production config look fine when it isn't:
   - A commented-out line (`# config.force_ssl = true`) is not set.
   - A `.sample` file (`.kamal/hooks/pre-deploy.sample`) never runs.
   - Every connection production names must exist in `config/database.yml`'s `production:` section:
     compare the `database:` / `connects_to` names in `config/environments/production.rb`,
     `config/cache.yml`, `config/cable.yml` and `config/queue.yml` with the keys under `production:`.
   - Every environment variable production's config reads (`ENV[...]`, `ENV.fetch`, `<%= ENV %>` in
     YAML) must reach the container: `config/deploy.yml` `env:` (clear or secret) and `.kamal/secrets`.
     Inside the container, `localhost` is the container itself.
   - Every file a runbook command needs at runtime (`docs/reference-data/`, `docs/user-guide/`)
     must be in the image: check `.dockerignore` and the `Dockerfile`.
   - What `bin/docker-entrypoint` runs on every start (`db:prepare` seeds a new database), and what
     `db/seeds.rb` does when `Rails.env.production?`.
   - Placeholders: `example.com`, `192.168.0.1`, `localhost:5555`, `your-user`.
   - Don't take a path for granted because config mentions it: the health check Kamal's proxy
     waits for (`/up`) must be routed in `config/routes.rb` (`bin/rails routes -g rails_health_check`: empty output means BLOCKED; a grep for "up" also
     matches `update` and `signup`, so it proves nothing), and
     every system tool the app shells out to at runtime (headless Chrome for PDFs, libvips) must be
     installed by the `Dockerfile`.
4. **Look beyond the checklist.** Skim `config/environments/production.rb`, `config/deploy.yml`,
   `Dockerfile`, `bin/docker-entrypoint`, `config/recurring.yml` and the ToDos/Defect files under
   `docs/context-prompts/active/` for anything that would break or expose production and has no
   item. Report each under **Found outside the checklist**, with evidence and a proposed item
   (ID in the right section) for Nik to add. Report each to Snag too (app `core` unless it's one
   app's, priority `high` when it blocks go-live), as in `.claude/skills/ship-block/references/report-to-snag.md`, and give its number.
5. **Write the report** to `docs/test-results/deploy-readiness-<YYYY-MM-DD>.md` in the shape below.
   Save it; commit it only if the user asks (then ship-block).
6. **Write the runbook** at the end of the report: the commands Nik runs, in order, each with what
   to check after it. Claude doesn't run any of them. It always starts with a backup of the
   production database and the uploaded files (from the second deploy on; on the first deploy,
   say there's nothing to back up yet), because a deploy can migrate.
7. **Reply** with the counts, the BLOCKED items (one line each), what Nik needs to decide or show,
   and the report's path. If the user asked for a deploy, start with why you didn't, then the same.

## Report shape

```markdown
# Deployment readiness: <YYYY-MM-DD>

* **Assessed:** <branch> at <sha> (origin/main <same | n commits ahead | as of the last fetch, <date>>), by Claude, report only
* **Checklist:** docs/context-prompts/active/BergstromDomain_Deployment_Readiness.md
* **Result:** <n> READY · <n> BLOCKED · <n> NEEDS NIK · <n> NOT CHECKED (of <n> items) · <n> found outside the checklist

## Blocking go-live
- **<ID> <item>**: <what's wrong>, `<file:line>`. Fix: <the change>.
- **<ID> <item>** (NEEDS NIK; also needs a repo fix): <the placeholder>, `<file:line>`. Fix: <the change, once Nik decides>.

## Waiting on Nik
- **<ID> <item>**: <the decision or the evidence needed>.

## All items
### Security
| ID | Item | Status | Evidence | Fix / next step |
|---|---|---|---|---|
| S1 | … | READY | `db/seeds.rb:23` `return if Rails.env.production?`; `spec/db/seeds_spec.rb` 9/9 | — |
(one table per section: Security, Data, Infrastructure, Email, Backup and restore, Monitoring)

## Found outside the checklist
- Snag #<N>: <finding, evidence>. Proposed item: <section ID: text>.

## Runbook for Nik
(Claude prepared this and ran none of it.)
1. **Before the deploy:** <backup command for the production database and the uploads; where it goes>
2. **Deploy:** <the GitHub Actions approval once it exists; until then `bin/kamal setup` the first time, then `bin/kamal deploy`>
3. **After the deploy:** <A1–A6 with exact commands, e.g. `bin/kamal app exec --reuse "bin/rails runner 'puts User.count'"`, `curl -fsS https://bergstromdomain.com/up`, reference:load through the data-import routine, `guide_pages:load[<folder>]` per folder then `guide_pages:retire`>
```
