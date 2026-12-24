# Block 0 checklist

These are the touch points of a new app's scaffold. They were taken from the Dossier scaffold (commit `30118dd`, 17 files) and the commit-tooling commit before it (`e809331`). `git show 30118dd` gives the full diff, but shared code has moved on since then (the left nav's Documentation section, for one). **Copy from the current Dossier code in the working tree, and use the old commit only as a list of which files to touch.**

The examples use **Logbook** (planned, not built yet): prefix `Logbook`, key `logbook`, route `logbook`, brand `Logbook`. Substitute your names. Docket, built 2026-12-19 from an earlier version of this checklist, is a finished example to compare with.

`scripts/check_scaffold.rb` checks items 1–20 automatically, apart from the content of the specs. Items marked *(by hand)* it can't judge.

## Commit tooling: first commit, `Main: build: …`

1. `.githooks/commit-msg`: add `Logbook` to `APPS="Main|Claude|Event_Tracker|Blog_Posts|Recipes|Dossier|Docket|Snag|Logbook|Photo_Album"` (before `Photo_Album`) and to the help `echo` line below it.
2. `.githooks/pre-push`: the same `APPS=` regex.
3. `.github/workflows/commit-lint.yml`: the same `APPS=` regex.
4. `.gitmessage`: add a `# Logbook` line in the apps comment list.

## Enums and authorisation

5. `app/models/app_permission.rb`: add `logbook: "logbook",` to `enum :app_name`, before `photo_albums`.
6. `app/models/user_app_setting.rb`:
   - add `logbook: "logbook",` to `enum :app_name`;
   - add `"logbook" => "Logbook"` to `DISPLAY_NAMES`;
   - **don't** add it to `LIVE_APPS` yet. Add a comment instead: `# Logbook is left out until it has a per-user setting of its own.`
7. `app/models/guide_page.rb`: add `logbook: "logbook",` to `enum :app_section` (before `admin`), and `"logbook" => "Logbook"` to `APP_SECTION_LABELS`.
8. `app/models/policy.rb`: in `app_name_for`, add `when :logbook then "logbook"` above the `:photo_albums` line.

## Routing, controller, navigation

9. `config/routes.rb`: add `get "logbook", to: "pages#logbook", as: :logbook` next to the other landing pages (`event_tracker`, `chronicle`, `cookbook`, `dossier`).
10. `app/controllers/pages_controller.rb`:
    - add `logbook` to `skip_before_action :set_left_nav, except: %i[ … ]`;
    - add `logbook` to `allow_unauthenticated_access only: %i[ … ]` (landing pages are public, unless the user answered otherwise);
    - add an empty `def logbook; end` action.
11. `app/controllers/concerns/navigable.rb`: add `return :logbook if controller == "pages" && action == "logbook"`.
    - If the app's controllers will live under a namespace (`Logbook::`), also add `return :logbook if controller_path.start_with?("logbook/")`.
    - Otherwise add its controller names to the `case` in the block that creates them.
12. `app/models/app_catalog.rb`: add `App.new(key: :logbook, brand: "Logbook", path_helper: :logbook_path, category: :personal, tagline: "…")` to `APPS`. The category (`:personal` or `:professional`) and the tag line come from the plan's `Category:` and `Tag line:` lines; ask the user if either is missing. The top nav's Personal Apps / Professional Apps menus are built from this list, sorted by brand, so `_top_nav.html.erb` doesn't change.
    - If the app has an `Upcoming.new(plan: "Logbook", …)` entry in `UPCOMING` (a planned app shown as Coming Soon on the home page), remove it in the same change, and take it out of `spec/models/app_catalog_upcoming_spec.rb`'s brand list: a built app must not also be Coming Soon. `scripts/check_scaffold.rb` checks this.
13. `app/views/layouts/_left_nav.html.erb`: add an `<% elsif @left_nav_section == :logbook %>` branch. Copy the current `:dossier` branch's shape, minus its Actions and Reference Data:
    - a Views section with a `left-nav-logbook-h3` heading and a link to `logbook_path` with the app icon;
    - a divider;
    - Documentation › How To, listing `guide_pages_for_section(:logbook)` as `left-nav-guide-page-link`s, falling back to the plain `user_guide_path` "User Guide" link when the app has no guide pages yet (which it won't in Block 0).

    Use the same collapsible-section markup (`left_nav_section_collapsed?`, `left_nav_section_toggle`). `scripts/check_scaffold.rb` checks for `guide_pages_for_section(:logbook)`.

## Landing page

14. `app/views/pages/logbook.html.erb`: a page header (`page-header--centered`, `h1.page-title`, `.page-header__subtitle` containing `<%= AppCatalog.fetch(:logbook).tagline %>`), then `render "shared/app_landing"` with `app_name:`, `hero_image: "logbook-hero.png"` and three `about:` cards. No `<%# path %>` comment on line 1.
15. `app/assets/images/logbook-hero.png`: copy of `docs/design/landing-pages/Logbook_Landingpage_Wide.png`. *(Checked for existence. If the source image is missing, tell the user. Don't substitute another app's hero.)*

## Specs (written first: Red)

16. `spec/features/pages/logbook_spec.rb`: new file, four sections, modelled on `spec/features/pages/dossier_spec.rb`:
    - **Happy:** heading and subtitle; the hero image renders through `[data-testid='app-landing']` with `alt='Logbook preview'`; three About card titles; the left nav has the `left-nav-logbook-h3` heading, a link back to `logbook_path`, and a User Guide link.
    - **Negative:** the left nav shows no other app's links; Uno User sees no `left-nav-actions-h2`.
    - **Alternative:** reachable from its app menu (`click_button "Personal Apps"`, then `within("[data-testid='top-nav-personal-apps-menu']") { click_link href: logbook_path }`; Professional Apps for a professional app); reachable by Charlie.
    - **Edge:** Gary Guest sees it without signing in (a Sign In link is present).
17. `spec/features/layouts/top_nav_spec.rb` and `spec/models/app_catalog_spec.rb`:
    - add Logbook, with its tag line, to the "Shows … in the 'Personal Apps' menu" shared example (or the Professional one);
    - update every brand-order list that includes its category (`%w[Chronicle Cookbook Docket Logbook Occasions Snag]` and the like) in both files, and the "exactly once" count in `app_catalog_spec.rb`;
    - add its tag line to "Gives each app its landing page subtitle as its tag line".
18. `spec/models/policy_spec.rb`: a `context "Logbook (…)"` under `can_create?`:
    - guest false; app_user false; content_creator, admin and system_admin true;
    - a `logbook` AppPermission override grants an app_user and revokes a content_creator;
    - another app's override doesn't apply.
19. `spec/models/app_permission_spec.rb`, `spec/models/user_app_setting_spec.rb`, `spec/models/guide_page_spec.rb`:
    - add `logbook` to the valid-name lists;
    - display-name/label examples;
    - "leaves out Logbook until it has a user setting of its own".
20. `spec/requests/left_nav_spec.rb`: "treats the Logbook landing page as its own section" (`get logbook_path`, then `current_session.reload.left_nav_section == "logbook"`).

## Docs

21. `CLAUDE.md`: the "What this is" bullet, the `app_name` enum list in Roles vs. classification, and the Apps list under Commit conventions. *(by hand)*
22. The planning doc: a "Done YYYY-MM-DD. Decisions confirmed at the Block 0 gate:" list under Block 0. *(by hand)*

## Deliberately not in Block 0

- `UserAppSetting::LIVE_APPS`, and the matching `Authentication#preferred_start_page_url` branch: add them when the app gets its own Settings page.
- Models, migrations, factories and reference data: Block 1+ (unless the plan says otherwise).
- ACTIONS / Reference Data left nav groups: add them with the pages they link to.
- `docs/user-guide/<app>/` pages and the story chapter: add them with the features they describe.
