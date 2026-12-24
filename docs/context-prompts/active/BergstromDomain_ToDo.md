# Outstanding ToDos — Core

Cross-cutting inconsistencies, cleanup items, and follow-ups noticed during testing or
refactoring that aren't tied to one specific sub-app — see the per-app
`<App>_ToDos.md` docs for those. A new one of those gets created for each new
app as it ships.

Add an item as soon as it's spotted, however small. Delete the line once it's actually fixed —
no "resolved" section here, git history already has that record.

## Open

- [x] **PENDING, must be done before publishing:** finish the sign-up process. Send the
      verification email (TODO in `RegistrationsController#create`), and stop pending and
      suspended users signing in (`SessionsController#create` never checks `User#status`).
      Details are in `BergstromDomain_Deployment_Readiness.md` › Auth / users. (2026-12-23, done: Snag #1, PRs #194, #196-#199.)
- [ ] Collapsible grouped panels in every app: Dossier's My Career › Skills makes each Skill
      Category panel a `<details open>` with a ▸/▾ summary (`.dossier-skill-group` in
      `application.css`). Pull it into a shared class (e.g. `.show-panel--collapsible`) and use it
      for other grouped lists, e.g. Browse previews, Cookbook's grouped lists and the Occasions
      People A–Z buckets.
- [x] `.data-table th` headers are nearly unreadable everywhere: a second `.data-table` block **Done:** Snag #5, fixed on feature/main-layout-fixes.
      in `application.css` (the "Data table" section, ~line 2160) sets
      `color: var(--color-secondary)` (#d9d3c9), which beats the first block's
      `--color-text-secondary`. Delete or merge the duplicate block so headers use a dark text
      colour in every app. Dossier's Skills tables override it locally (`.dossier-skill-table th`).
- [ ] Consider enabling Bullet suite-wide in the test env (`Bullet.raise = true`) so any new N+1
      fails specs instead of only showing up in the dev log. For now only the pages in
      `spec/requests/eager_loading_spec.rb` are guarded, via `without_n_plus_one_queries`
      (`spec/support/bullet_helpers.rb`). Add new list pages there, especially as Cookbook
      reuses the shared filter/browse patterns.
      **Count (step 3e, 2026-12-16):** with `Bullet.raise = true` today, 88 of the 1866 request and
      non-JS feature examples (32 files) would fail: 7 on a USE (2 deliberate, 5 real Chronicle
      N+1s) and 81 on AVOIDs only, almost all redirect or empty-result false alarms. Decision:
      keep the opt-in report mode (`BULLET_REPORT=`). After the January survey fixes, consider
      raising on USE only (`unused_eager_loading_enable = false`), which would fail 0. Details and
      the 36 unguarded list pages: `docs/test-results/n-plus-one-survey-2026-12.md`.
- [x] Left nav active-link highlighting: `ApplicationHelper#left_nav_link_class` (adds **Done:** Snag #7, fixed on feature/main-layout-fixes.
      `left-nav-link--active` for the current controller) exists, but no app's left nav uses it.
      Wire it into every app together, ideally matching on path rather than controller, since
      Cookbook's Browse, Filter and Find By Ingredients pages all share `RecipesController`.
- [x] Left nav bottom hidden behind the footer: `.left-nav` (`application.css`) is **Done:** Snag #8, fixed on feature/main-layout-fixes.
      `height: 100vh` but starts below the 56px top bar, so its last ~104px sit behind the footer
      and can't be scrolled into view — on the Cookbook nav that's the Documentation › User
      Guide link (measured at 1400×757: nav 56–813px, footer from 709px). Size it to the space
      between top bar and footer (e.g. `height: 100%`/stretch) instead of the window. Found
      while capturing guide images; the left-nav screenshots in
      `spec/features/guide_pages/story_guide_images_spec.rb` work around it by setting the nav's
      height to auto — remove that once fixed.
- [ ] Settings › Contacts: resolve the eager loading (Bullet) warning on the Contacts page
      (`ContactsController#index`, `app/controllers/contacts_controller.rb:9`). Reproduce with the
      n-plus-one-hunter subagent, fix the `includes`/`preload`, and add a two-record guard to
      `spec/requests/eager_loading_spec.rb`.
- [ ] Test Results Dashboard misses Cookbook and User Guide specs:
      `RspecMetrics::AppMapper::TOPICS_BY_APP` has no `Recipes` entry (recipes, cuisines,
      food_types, languages, ingredient sections/ingredients, recipe services) and no mapping for
      `guide_pages`/`guide_page`/`guide_images`/`guide_page_loader`, so `RspecMetrics::Formatter`
      skips those specs with an "unmapped" warning and they never reach Grafana.
- [ ] **Recurring, for each new app or Info page:** update Gary's top-bar screenshots and
      Chapter 1 (`docs/user-guide/story/01_gary_looks_around.md`). Re-take them with
      `GUIDE_SCREENSHOTS=1 bundle exec rspec spec/features/guide_pages/story_guide_images_spec.rb -e "Gary Guest"`
      (the Apps and Info menus, and each app's landing page and left nav), and add the new app
      to the chapter's "Finding Your Way Around an App" section.
- [ ] **Recurring, for each new app or feature:** update the User Guide.
      * The story (`docs/user-guide/story/`): add it to the chapter of the first persona who can
        use it, and check `spec/features/guide_pages/story_world_spec.rb` still holds.
      * The app pages (`docs/user-guide/<app>/`), with screenshots from that app's
        `spec/features/<app>/guide_images_spec.rb` (taken in the story world,
        `spec/support/guide_story_world.rb`). A new app gets its own folder, a `GuidePage`
        `app_section`, and its Documentation menu listing its pages.
      * Load the folder with `bin/rails guide_pages:load[<folder>]`, and add it to the load step
        in `BergstromDomain_Deployment_Readiness.md`. A page that's removed goes in
        `docs/user-guide/retired.yml` (`bin/rails guide_pages:retire`).
- [ ] **Future Enhancement: How should Users request to become Content Creators?** Today a
      user has to ask the system admin outside the site, and the guide says there's no button
      for it yet (Chapters 3 and 5, and Sam's page). Options: a "Request Content Creator" button
      in User Settings that puts the request in User Management for a system admin to approve
      (like sign-up requests), or a reason field and an email to system admins. Decide whether
      the request is for every app or per app (`AppPermission`).
- [ ] **Future Enhancement: How should Users request reference data?** Content Creators can't
      add Blog Categories, Cuisines, Food Types, Languages, Event Types, Social Media Platforms or
      most of Dossier's lists, and have to ask an admin outside the site (Chapter 4). Options: a
      "Suggest A …" link next to each list's admin-only Add link, collected on a page where admins
      approve (creating the item) or decline; or let Content Creators add items that stay
      pending until an admin approves them. Dossier's import could use the same queue for the
      Reference Data a master CV names but that doesn't exist yet.

## Review findings not fixed: feature/bullet-report-mode (2026-12-16)

- [ ] [5] spec/support/bullet_helpers.rb:164 (as of 483d673): the BULLET_REPORT before(:suite) truncation and after(:suite) summary only run with the variable set, so no spec covers them. Fix: move them into `BulletReport.start!/finish!` methods and spec those. (pr-test-analyzer)
- [ ] [3] spec/support/bullet_helpers.rb:28 (as of 483d673): the COUNTER_CACHE kind mapping is untested. Fix: a spec that calls `.size` on an unloaded has_many for two records while recording. (pr-test-analyzer)
- [ ] NOT BLOCKING spec/requests/bullet_report_spec.rb:60 (as of 483d673): "Leaves Bullet off and writes nothing when not recording" never reaches `capture!` (Bullet's middleware is skipped when Bullet is off). Fix: also run `without_n_plus_one_queries { BlogPost.includes(:user).first }` outside recording and expect no report file. (test-code-reviewer)

## Review findings not fixed: feature/production-seeds-safety (2026-12-17)

- [ ] [5] spec/db/seeds_spec.rb (as of fa8a78f): every example stubs production, so nothing proves that development seeding still runs past the `return if Rails.env.production?` in db/seeds.rb:23 and creates the personas. Fix: one Alternative Paths example outside production that loads db/seeds.rb (image attachment stubbed) and expects a persona email; or note a manual `bin/rails db:seed` on a fresh development database. The dev credential password is 27 characters, so the new 12-character rule doesn't stop dev seeding. (pr-test-analyzer)
- [ ] MEDIUM app/services/reference_data_loader.rb:139 (as of f4faa5a): `check_work_folder!` checks `<dir>/log.json`, but `log_for` merges the OUT file itself, so `OUT=…/log-2.json` isn't checked. Fix: check `Pathname(OUT)` with the log.json rules on a real run. (silent-failure-hunter)
- [ ] MEDIUM app/services/reference_data_loader.rb:150 (as of f4faa5a): an approval without `block` or `database` (or with a typo) passes the check and is silently not used, so the block logs `"approval": null`. Fix: require both as Strings, or have the rake warn when a saved block has no approval. (silent-failure-hunter)
- [ ] MEDIUM lib/tasks/reference.rake:17 (as of f4faa5a): on the error path `write` runs before `abort`; if writing OUT fails, the original message shows only as a backtrace cause. Fix: `warn "Stopped: …"` before writing, or rescue `SystemCallError` and add "log not written" to the message. (silent-failure-hunter)
- Still open from #164, in `docs/test-results/reference-load-2026-12-16.md`: F3 (cause not printed by the rake task), F9, T2–T6.

## Found by the database-changes evals (2026-12-17)

- [x] Seven unique indexes are case-sensitive while their model validates `uniqueness: { case_sensitive: false }` (database-changes rule 5): `blog_categories.name`, `cuisines.name`, `event_types.name`, `food_types.name`, `languages.name`, `guide_pages.title`, `social_media_platforms.name`. Two concurrent requests can save "Thai" and "thai". Fix: per table, a migration that checks for case-different duplicates (stop and name them), then replaces the index with one on `lower(<col>)`, like `index_dossier_industries_on_lower_name`. Before go-live, since production starts empty. (database-changes eval unique-without-index) **Done:** Snag #22, fixed in PR #206.

## Readiness checklist additions proposed by the first deploy-readiness runs (2026-12-17, later)

Add to `BergstromDomain_Deployment_Readiness.md` when the January go-live work starts (Nik: "future").
- [x] **I9 The health check answers:** `/up` is routed to `rails/health#show` (Kamal's proxy waits for it), with a request spec. **Done:** Snag #23, fixed in PR #200.
- [x] **I10 Runtime tools are in the image:** everything the app shells out to (headless Chrome for PDF export, libvips) is installed by the `Dockerfile`. **Done:** Snag #24, fixed in PR #201.
- [x] **D7 Uniqueness holds in the database:** every `uniqueness: { case_sensitive: false }` has a `lower(...)` unique index (the seven above). (2026-12-23, duplicate of Snag #22 (closed as #25).)
- [ ] **S11 Separate production credentials:** `config/credentials/production.yml.enc` with its own key, not development's file.

## Review findings not fixed: feature/main-personal-professional-apps (2026-12-17)
- [x] MEDIUM app/views/layouts/_app_menu.html.erb:17 (as of f5e6806): a category with no apps would show a menu button that opens an empty list. Fix: a spec that every `AppCatalog::CATEGORIES` has at least one app, or skip the menu when `apps` is empty. (silent-failure-hunter) **Done:** Snag #27, fixed on feature/main-layout-fixes.
- [ ] [3] spec/models/app_catalog_spec.rb:21 (as of f5e6806): "Gives every app a one-sentence tag line" only checks a capital and a full stop (`/\A[A-Z].*\.\z/`), so two sentences pass; the exact wording is checked by the landing page and top nav specs. Fix: `/\A[A-Z][^.]*\.\z/`, or rename the example. (pr-test-analyzer, test-code-reviewer)
- [ ] [3] spec/features/layouts/top_nav_spec.rb:63 (as of f5e6806): the bold/italic markup is checked on Cookbook's item only (one partial renders every item). Fix: loop over `AppCatalog.all` in both menus. (pr-test-analyzer)
- [ ] [2] spec/features/pages/chronicle_spec.rb:20 (as of f5e6806): "Shows no other app's left nav links" would still pass if the page fell back to the Occasions section. Fix: assert `left-nav-chronicle-h3` is present and `event_tracker_path` absent. (test-code-reviewer)
- [ ] [2] spec/features/pages/chronicle_spec.rb:42 (as of f5e6806): the Gary Edge Case repeats the Happy Path visit. Fix: assert the title too, or make it a real edge (a signed-in persona sees the same subtitle). (test-code-reviewer)
- [ ] [2] spec/models/app_catalog_spec.rb:27 (as of f5e6806): "Builds an app from valid attributes" reads back its own input. Fix: test the string-to-symbol normalisation (`key: "recipes", category: "personal"`). (test-code-reviewer)

## Review findings not fixed: feature/main-personal-professional-themes (2026-12-18)
- [x] [6] app/assets/stylesheets/application.css:2250 (as of c93edb3): `.email-unverified` uses `var(--color-error)`, which neither theme defines (already on main), so it falls back to the text colour; theme_tokens_spec checks defined tokens, not used ones. Fix: a Negative Path example that every `var(--color-…)` used is defined in `:root`, then switch the rule to `--color-danger`. (pr-test-analyzer) (2026-12-23, done: Snag #33, PR #198.)
- [ ] [5] spec/assets/theme_tokens_spec.rb:29 (as of c93edb3): CONTRAST_PAIRS leaves out hover and raised-surface pairs (primary-text on primary-dark, secondary and danger button text on their hover colours, text-secondary and accent on surface-raised, nav-text-muted on nav-bg). Fix: add them. (pr-test-analyzer)
- [ ] [5] app/views/layouts/application.html.erb:15 (as of c93edb3): nothing proves the dark palette reaches the browser. Fix: one `js: true` feature spec comparing body's computed background on dossier_path and chronicle_path. (pr-test-analyzer)
- [ ] [3] spec/helpers/theme_helper_spec.rb:7 (as of c93edb3): hard-codes `:dossier`. Fix: loop over `AppCatalog.all` and expect each app's category as its theme. (pr-test-analyzer)
- [ ] [3] spec/assets/theme_tokens_spec.rb:157 (as of c93edb3): the completeness check covers colour tokens only; dropping `--font-family-heading` or `--radius-button` from Professional goes unnoticed. Fix: expect those two in the Professional block. (pr-test-analyzer)
- [ ] [2] spec/helpers/theme_helper_spec.rb:22 (as of c93edb3): the Negative Path case (a User Guide page falls back to Personal) reads as an Alternative Path. Fix: move or rename it. (pr-test-analyzer)

## Review findings not fixed: feature/main-home-page-logo (2026-12-18)
- [ ] [2] spec/requests/tab_icon_spec.rb:48 (as of fec9862): the PNG check proves only a 512×512 PNG, not that it is the Mountain Stream logo. Fix: re-render it from the SVG in a rake task and compare, or accept the gap (a checksum is brittle). (pr-test-analyzer)
- [ ] [2] spec/requests/tab_icon_spec.rb:27 (as of fec9862): "no placeholder red circle" adds nothing beyond the Edge Cases check that icon.svg equals the logo. Fix: drop it, or replace it with a layout that must not link the icon if one is ever added. (pr-test-analyzer, test-code-reviewer)
- [ ] nit spec/requests/tab_icon_spec.rb (as of fec9862): the two file checks (icon.svg equals the logo, PNG size) read files, not responses, so they sit oddly in a request spec. Fix: move them to spec/assets/ beside theme_tokens_spec.rb. (test-code-reviewer)
- [x] [1] app/views/pwa/manifest.json.erb (as of fec9862): the PWA manifest points at /icon.png, which is now the logo; no spec covers it. Fix: none needed unless the phone home-screen icon (Q-B2, deferred) is built. (pr-test-analyzer) **Done:** Snag #42, Won't Do: no phone home-screen icon planned (Nik, 2026-12-24).

## Review findings not fixed: feature/main-professional-coming-soon (2026-12-19)
- [ ] HIGH (part) `spec/models/app_catalog_upcoming_spec.rb:10` (as of af8f583): a landing image whose name doesn't match its plan doc (`AI-Assisted_Testing_Landingpage_Wide.png`, a different case) reads as "no image yet", so the app is quietly left out of Coming Soon. The Tag line half is fixed. Fix: glob `docs/design/landing-pages/*_Landingpage_Wide.png` and fail on an image with no `*_App.md` of the same name (built apps' docs may live in `archive/` under another name, so map those first). (silent-failure-hunter)
- [ ] MEDIUM `spec/models/app_catalog_upcoming_spec.rb:13` (as of af8f583): only `future/` and `active/` plan docs count; one in another folder is ignored without a word. Fix: say so in the header comment. (silent-failure-hunter)
- [ ] [3] `app/models/app_catalog.rb:58` (as of af8f583): `Upcoming.new(category: nil)` (and `App.new`) raise NoMethodError instead of ArgumentError like other bad input. Fix: a Negative Path example and `category&.to_sym`. (pr-test-analyzer)

## Review findings not fixed: feature/main-home-page (2026-12-20)
- [ ] [4] app/javascript/controllers/carousel_controller.js dragStart (as of 73a58b1): the pointercancel clean-up and the drag being forgotten after its click (Enter on the front card after a drag that ended off the ring) have no spec. Fix: a js example that drags off the ring's bottom, then sends Enter to the front link and expects the app's page. (pr-test-analyzer)
- [x] MEDIUM app/views/layouts/_top_nav.html.erb (as of 73a58b1): the top bar is 465 px wide on a 390 px phone on every page, so pages scroll sideways; found checking the home page at phone width. Fix: Snag #114 (development). (manual check) (Not a snag, 2026-12-23: tracked as Snag #114.)

## Review findings not fixed: feature/sign-up-active-only (2026-12-22)
- [ ] LISTED app/controllers/settings_controller.rb (as of fd908d7): Gary has no refused-case spec on the PATCH/POST actions (update, update_password, update_preferences, the three app settings, resend_verification). Fix: one request spec per action expecting the sign-in redirect; resend_verification comes with Block 3. (persona-permission-auditor)
- [ ] LISTED config/routes.rb:3 (as of fd908d7): `resource :session` routes edit, show and update, which have no action (404). Fix: `only: %i[new create destroy]`. (persona-permission-auditor)
- [ ] [4] spec/requests/settings_spec.rb (as of fd908d7): new file has no Alternative Paths section. Fix: e.g. Delete Account by Charlie or Adam also ends every session. (pr-test-analyzer, test-code-reviewer)
- [ ] [2] spec/requests/authentication_spec.rb (as of fd908d7): "Ends Pat's open session" signs Pat in while active, then sets pending, instead of a session created for an already-pending user (design N6). Fix: `pat.sessions.create!` with a signed cookie. (pr-test-analyzer)
- [ ] [4 data] spec/requests/sessions_spec.rb (as of fd908d7): the Start Page table has no row that falls through to root_url. Fix: one example with app settings present but start_page left at its default. (test-code-reviewer)
- [ ] spec/features/system_admin/user_actions_spec.rb:5-8 (as of fd908d7): old `let!`s use "Alex" and an unnamed Sam instead of the personas; the new suspend examples rely on them. Fix: rename to Uno User and Sam SysAdmin. (test-code-reviewer)
- [ ] [3] spec/channels/application_cable/connection_spec.rb (as of fd908d7): no Alternative Paths or Edge Cases. Fix: Sue connects again once reactivated; a signed cookie for a deleted session is rejected. (pr-test-analyzer)
- [ ] [2] app/controllers/system_admin/users_controller.rb:38-41 (as of fd908d7): nothing shows the Suspend transaction rolls the status back if ending the sessions fails. Fix: optional fault-injection request spec (stub destroy_all to raise, user still active). (pr-test-analyzer)

## Review findings not fixed: feature/sign-up-verification-email (2026-12-22)
- [ ] [6] spec/requests/sessions_spec.rb (as of 3698023): the sign-in and password-reset rate limits are untested; Block 1 dropped E4 as untestable, but stubbing `SessionsController.cache_store.increment` (as registrations_spec.rb now does) tests it. (pr-test-analyzer)
- [ ] [2] spec/models/user_email_verification_spec.rb (as of 3698023): "Isn't verified until verify_email! is called" is a success case sitting in Negative Path. Fix: move it to Happy Path. (pr-test-analyzer)
- [x] LISTED config/routes.rb:10 (as of 3698023): /letter_opener (development only) has no sign-in: anyone who can reach the dev server reads captured emails and their tokens. Accepted for development; the mount is development-only and a spec proves it isn't routed elsewhere. (persona-permission-auditor) (Not a snag, 2026-12-23: accepted: development only, not routed elsewhere.)
- [ ] LISTED app/controllers/registrations_controller.rb (as of 3698023): a signed-in user can still submit Sign Up and create another pending account. Fix: redirect signed-in users away from sign-up (later). (persona-permission-auditor)

## Review findings not fixed: feature/sign-up-resend-verification (2026-12-22)
- [ ] MEDIUM app/controllers/settings_controller.rb, email_verifications_controller.rb (as of 94d8cd2): a verification email that fails to send shows up only in Solid Queue's failed jobs; the user has already been told it was sent. Fix: check failed jobs (Mission Control) until there is an error tracker; part of the go-live monitoring work. (silent-failure-hunter)
- [ ] [3] spec/features/auth/resend_verification_spec.rb (as of 94d8cd2): only Happy Path and Alternative Paths; the refused and edge cases are request specs (the file says so). Fix: accept, or add a browser Negative Path (unknown address, same notice). (pr-test-analyzer)
- [x] [2] spec/requests/email_verifications_spec.rb, settings_spec.rb (as of 94d8cd2): the rate-limit specs stub the counter for any key, so they don't prove the count is per IP. Accepted, as in Block 2. (pr-test-analyzer) (Not a snag, 2026-12-23: accepted, as in Block 2.)
- [x] LISTED (as of 94d8cd2): Gary and Pat/Sue have no refused specs on the Settings PATCH actions; already listed under feature/sign-up-active-only above. (persona-permission-auditor) (Not a snag, 2026-12-23: same as the Settings PATCH line under feature/sign-up-active-only.)

## Review findings not fixed: feature/sign-up-admin-approval (2026-12-23)
- [ ] MEDIUM app/controllers/email_verifications_controller.rb (as of 6925fb5): a new-sign-up email that fails to send shows only in Solid Queue's failed jobs; same as the verification email (listed under feature/sign-up-resend-verification). (silent-failure-hunter)
- [ ] LISTED app/controllers/system_admin/users_controller.rb (as of 6925fb5): Sam can still suspend himself or change his own role through the controller, and `role` with an unknown value gives a 500; already in the plan's Deferred list. (persona-permission-auditor)
- [x] [2] spec/support/authentication_helpers.rb (as of 6925fb5): Dan Daemon is listed as active, but his only use so far makes him suspended for one case (the example says so). Accepted. (pr-test-analyzer) (Not a snag, 2026-12-23: accepted: the example says so.)

## Review findings not fixed: feature/sign-up-production-mail (2026-12-23)
- [ ] HIGH config/environments/production.rb (as of 602d82d): a missing `postmark.api_token` doesn't stop production from starting; every email then fails in the background while users see "check your inbox". Covered for now by runbook step 5 (check the token before go-live). Nik's decision: make production refuse to boot without it (keeping the asset build, which runs with SECRET_KEY_BASE_DUMMY, working); a deploy before the credential exists would then fail. (silent-failure-hunter)
- [ ] MEDIUM app/jobs/application_job.rb (as of 602d82d): mail jobs aren't retried on a temporary Postmark or network error. Fix: `retry_on` for network errors on ActionMailer::MailDeliveryJob. (silent-failure-hunter)
- [ ] MEDIUM (as of 602d82d): no job dashboard or alert on failed mail jobs; failures are only in solid_queue_failed_executions and the log. Fix: Mission Control or an alert, with the go-live monitoring work. (silent-failure-hunter)

## Review findings not fixed: feature/main-case-insensitive-unique-indexes (2026-12-24)
- [ ] MEDIUM app/controllers/{cuisines,blog_categories,event_types,food_types,languages,social_media_platforms,guide_pages}_controller.rb create/update (as of 302d836): if two admins save "Thai" and "thai" at the same moment, the second gets a 500 (ActiveRecord::RecordNotUnique) instead of "Name has already been taken"; not new (an exact-duplicate race already did this), only widened to case. Fix: rescue RecordNotUnique in create/update and add the error to the field the index names. (silent-failure-hunter)
- [ ] [5] db/migrate/20261223214041_make_reference_name_indexes_case_insensitive.rb (as of 302d836): the duplicate guard has no spec; covered by the deploy notes' query, which Nik runs on production before deploying. (pr-test-analyzer)

## Review findings not fixed: feature/main-layout-fixes (2026-12-24)
- [ ] [4] `spec/features/layouts/top_nav_phone_spec.rb:34` (as of f77e788): `top_bar_overflows?`, and `rect("left-nav")`/`footer_top` in `left_nav_height_spec.rb:25`, read the layout once after a waiting matcher; a late font or image could change it. Fix: if they ever flake, poll until settled inside `Timeout.timeout(Capybara.default_max_wait_time)`, as `spec/support/evidence.rb` does. (test-code-reviewer)
- [ ] [3] `spec/views/layouts/app_menu_spec.rb:13` (as of f77e788): checks only that each Personal app's brand and tag line appear, not that each is a link to its own path, and Professional apps aren't rendered there. Fix: render both categories and assert `have_link(href: public_send(app.path_helper))` plus the `.app-menu__tagline` text. (test-code-reviewer)
- [ ] [3] `spec/features/layouts/top_nav_phone_spec.rb:58` (as of f77e788): Gary's refused System Admin case checks only the missing heading, not the missing User Management link that Adam's case checks. Fix: add `expect(menu).to have_no_link("User Management")`. (test-code-reviewer)
- [ ] [3] `app/views/layouts/_top_nav_menu.html.erb:22` (as of f77e788): leaving out an empty Menu section (`next if links.empty?`) has no spec; every category has apps today. Fix: a view spec with AppCatalog stubbed. (pr-test-analyzer)
- [ ] [3] Several new layout specs skip sections (no Negative Path in `top_nav_user_picture_spec.rb` and `left_nav_height_spec.rb`; no Alternative Paths/Edge Cases in `app_menu_spec.rb`). The sections there are correctly named. Fix: add cases where one exists. (pr-test-analyzer)
