# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

The Rails app behind bergstromdomain.com — a personal platform hosting several sub-apps
under one auth/permission system. Each app has a technical name (the `app_name` value in
`AppPermission`/`UserAppSetting`, the commit prefix), a user-facing brand and a
category: **Personal** (light theme, "Personal Apps" menu) or **Professional** (dark theme,
"Professional Apps" menu). `app/models/app_catalog.rb` holds each app's category and tag line;
`ThemeHelper#app_theme` sets `<body data-theme>` from it.
- **Event_Tracker** → "Occasions" [Personal] (people, events, event types): implemented.
- **Blog_Posts** → "Chronicle" [Personal] (blog posts, categories, comments, reactions): implemented.
- **Recipes** → "Cookbook" [Personal] (recipes, cuisines, food types, languages): implemented, per
  `docs/context-prompts/archive/Cookbook_App.md`. Import Recipes is still pending.
- **Dossier** → "Dossier" [Professional] (CV master data: profile, engagements, assignments, achievements,
  skills, credentials, CV variants): per `docs/context-prompts/active/Dossier_App.md`. Phase 1
  is built and parked (2026-12-13): Blocks 0–8 and 12 (import, achievements, skill insights incl.
  Skill versions, credentials, experience stats, Word/PDF export, CV Variants, private
  Colleagues/Vendors/Customers/Staff), plus Contributions, Soft Skills and Timeline gaps. Blocks
  9–11 (CV templates, extra styles, LinkedIn view, public portfolio) are in the doc's DEFERRED /
  PHASE 2. Models live under
  the `Dossier::` namespace (tables `dossier_*`, URLs `/dossier/...`); reference-data pages share
  `Dossier::ReferenceDataController`.
- **Docket** → "Docket" [Personal] (to-do lists with shared owners): in progress, per
  `docs/context-prompts/active/Docket_App.md`; Block 0 (scaffold and landing page) done.
- **Snag** → "Snag" [Personal] (defect reports on the site, from report to fix): in progress, per
  `docs/context-prompts/active/Snag_App.md`; Blocks 0 (scaffold and landing page), 1 (report a snag), 2 (My Snags, edit your own while New), 3 (All Snags for admins, with filters, sorting and the admin fields), 4 (comments between the reporter and the admins), 5 (Report A Snag in the footer, with the page and its app) and 6 (`snag:report` for Claude Code in the terminal, `snag:import_todos` for the ToDo files) done.
- **Photo_Album**: reserved enum value only (planned as "Gallery", Personal).

Development follows strict Red → Green → Refactor TDD: when asked to add a feature or fix a
defect, write or adjust the spec first.

## Commands

```bash
bin/setup                 # bundle install + db:prepare + starts bin/dev (add --skip-server to skip)
bin/dev                   # start Rails dev server

bin/rails db:prepare      # create/migrate dev db
RAILS_ENV=test bin/rails db:prepare

bundle exec rspec                                          # full suite
bundle exec rspec spec/models/event_spec.rb                 # single file
bundle exec rspec spec/models/event_spec.rb:42               # single example at line
bundle exec rspec --exclude-pattern "spec/features/**/*_spec.rb"  # everything but system tests
bundle exec rspec spec/features/                             # system tests only (Capybara + Chrome)
COVERAGE=1 bundle exec rspec                                  # enforce SimpleCov 90% minimum
BULLET_REPORT=tmp/bullet.jsonl bundle exec rspec spec/requests  # Bullet on (not raising) in request +
                            # non-JS feature specs; every N+1/unused eager load → one JSON line (spec/support/bullet_helpers.rb)
                            # Without it, request + non-JS feature specs run with Bullet raising on N+1
                            # (USE) only; without_n_plus_one_queries guards raise on every check

bin/rubocop                # lint (rubocop-rails-omakase base + .rubocop_todo.yml)
bin/rubocop -A              # autocorrect
bin/brakeman --no-pager -i config/brakeman.ignore   # static security scan (config/brakeman.ignore holds reviewed false positives)
bundle exec bundler-audit check --update   # gem vulnerability scan (.bundler-audit.yml ignores)
bin/importmap-audit         # JS dependency vulnerability scan (config/importmap-audit.yml ignores —
                            # bin/importmap audit itself has no ignore mechanism, unlike bundler-audit)
```

CI (`.github/workflows/`) runs all of the above (brakeman, bundler-audit, importmap audit,
rubocop, rspec non-feature specs, rspec feature specs) plus a commit-message linter on every
PR — see Commit conventions below.

## Architecture

**Auth**: Custom, not Devise. `Session` records (not just cookies) back authentication;
`Current` (`ActiveSupport::CurrentAttributes`) holds the request-scoped session/user. The
`Authentication` concern (`app/controllers/concerns/authentication.rb`) is included in
`ApplicationController` and requires auth by default — use
`allow_unauthenticated_access only: %i[...]` per controller to opt specific actions out (see
`EventsController` for the public/authenticated split on index vs. mutating actions).

**Roles vs. classification — two independent axes of access control:**
- `Roleable` concern (on `User`): `role` enum — `app_user`, `content_creator`, `admin`,
  `system_admin`. Governs *what a user is allowed to do in general*.
- `Classifiable` concern (on `Event`, `Person`): `classification` enum — `restricted`,
  `contacts`, `unrestricted`. Governs *who can see a specific record*: unrestricted is
  public, contacts is visible to the owner's confirmed contacts (`Contact.confirmed_between?`),
  restricted is owner/admin only.
- `Policy` (`app/models/policy.rb`) is the single authorization gate — `can_read?/create?/update?/delete?`.
  It layers in `AppPermission`, a per-user-per-app override (`app_name` enum:
  `event_tracker`/`blog_posts`/`recipes`/`dossier`/`docket`/`snag`/`photo_albums`) that lets an individual user's
  create/update/delete rights be granted or revoked independently of their global role —
  this is how a `content_creator` could be restricted to one sub-app. Controllers check it in every
  write action and redirect on failure (details in rails-conventions).
- `system_admin` role additionally gates the `SystemAdmin::` namespace
  (`SystemAdmin::BaseController#require_system_admin!`), used for approving/suspending/rejecting
  user registrations and changing roles — separate from the `Policy`/`AppPermission` system.

**App code conventions**: before writing or changing code under `app/`, `config/routes.rb`,
`config/recurring.yml` or `db/migrate/`, load the `rails-conventions` skill
(`.claude/skills/rails-conventions/`). It holds the patterns to copy: soft delete and purge
jobs, `Dossier::Dated` dates, `friendly_id` look-ups, Policy checks, reference-data
controllers, Browse, import/export, the Occasions domain details, view file headers,
stylesheets (`application.css` only), buttons, the left nav shape and page sizing.

**Testing**: RSpec + FactoryBot + Capybara (system specs use real Chrome, see CI's
`google-chrome-stable` install) + shoulda-matchers + database_cleaner (transactional by
default, truncation for `js: true` specs). SimpleCov enforces 90% minimum coverage when
`COVERAGE=1` is set. `spec/rails_helper.rb` is the entry point for Rails specs (loaded via
`.rspec`'s `--require spec_helper`, which in turn needs `rails_helper` required explicitly at
the top of Rails-aware spec files per convention).

**Named test personas** (`spec/support/authentication_helpers.rb`) — a consistent cast used
across all feature specs, verbatim from the file's header comment:

```
Gary Guest               — unauthenticated visitor, no account, no let declaration needed
Pat Pending              — create(:user)                      status: "pending"
Sue Suspended            — create(:user)                      status: "suspended"
Uno User                 — create(:user)                      status: "active"      app_user role
Ulrika User              — create(:user)                      status: "active"      app_user role
Charlie Content Creator  — create(:user, :content_creator)    status: "active"      content_creator role
Chris Content Creator    — create(:user, :content_creator)    status: "active"      content_creator role
Curtis Content Creator   — create(:user, :content_creator)    status: "active"      content_creator role
Adam Admin               — create(:user, :admin)              status: "active"      admin role
Sam SysAdmin             — create(:user, :system_admin)       status: "active"      system_admin role
Rita Root                — create(:user, :system_admin)       status: "active"      system_admin role
Dan Daemon               — create(:user, :system_admin)       status: "active"      system_admin role
```

Rita Root and Dan Daemon are extra System Admins, used only when a case needs more than one (for
example "every System Admin is emailed"); Sam stands for the role everywhere else, so permission
matrices keep their ten columns.

All factory users default to `status: :active` and `password: "password123"`. Gary Guest is
the only persona who is not signed in — just visit the path directly (no `let` declaration
needed).

**Four-section spec structure**: model and service specs (see `spec/models/event_spec.rb`,
`spec/models/person_spec.rb`, `spec/models/user_spec.rb`,
`spec/services/export_service_spec.rb`, `spec/services/import_service_spec.rb`) are organized
into exactly four sections, in this order:

1. `Happy Path`
2. `Negative Path`
3. `Alternative Paths`
4. `Edge Cases`

Use these exact names (this capitalisation, `Alternative Paths` plural) as the `describe` strings
and in the `# 1) Happy Path ───` banner comments. `lib/rspec_metrics/formatter.rb` groups the
Grafana test metrics by these exact strings, so put any qualifier in a nested `context`, not in
the section name (`"Happy Path (Organisation)"` falls out of the buckets). New specs should follow the same structure and ordering as these existing files.

## Manual testing

Automated coverage (rspec, rubocop, brakeman, bundler-audit) is necessary but not
sufficient. Before opening a PR for a new feature, manually exercise it end-to-end via
`bin/dev` in a real browser — automated specs verify code correctness, not that the feature
actually works and feels right to use.

## Commit conventions

Commit messages (and thus PR titles containing them) are enforced by both a local
`.githooks/commit-msg` hook and CI (`.github/workflows` commit-lint job) with the exact
format:

```
<App>:\t<type>:\t<description (min 10 chars)>
```

Apps: `Main`, `Claude`, `Event_Tracker`, `Blog_Posts`, `Recipes`, `Dossier`, `Docket`, `Snag`, `Photo_Album` (use the app the
change belongs to; `Main` for cross-cutting/infra work; `Claude` for Claude Code tooling under `.claude/` —
skills, subagents, hooks, hookify rules, settings — e.g. `Claude: feat: add migration-reviewer subagent`,
with `test` for skill evals). Types: `feat`, `fix`, `refactor`, `test`,
`chore`, `docs`, `style`, `perf`, `build`, `revert`. The hook regex (`[[:space:]]+`) between
sections accepts a tab or one-or-more plain spaces; `.gitmessage` and the hook's help text
model it as a tab, but actual history uses a single space (e.g. `Main: fix: pre-push hook no
longer fails on an empty commit range`) — match that, not the template. Run `git config
commit.template .gitmessage` / ensure `core.hooksPath` points at `.githooks` if commits are
being rejected unexpectedly.

**Merging a branch back to `main`**: this repo has no auto-merge — pushing a branch only
creates it on the remote. `main` only advances once a PR for that branch is opened and
merged **in the GitHub UI** (by the repo owner); there is no CLI/API step that accomplishes
this from within a session. After push, wait for that merge to happen before running `git
checkout main && git pull` — pulling beforehand just leaves local `main` unchanged and stale.
This matters most when starting a new branch that needs to build on work just pushed: branch
from `main` only after confirming (via `git pull`, or `git log --oneline -3 main` showing the
expected merge commit) that the merge has actually landed, rather than assuming it has.
