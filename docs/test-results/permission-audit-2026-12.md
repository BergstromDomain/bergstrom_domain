# Permission audit, December 2026 (go-live check)

Run on 2026-12-15 with the `persona-permission-auditor` subagent (step 3c), one app at a time, on
branch `feature/claude-feature-plan-permission-auditor` @ `ab3efe6`. That branch changes no app
code, so this is the code on `main` at `ee3c0dd`. **Report only: nothing was fixed in this step.**
Each to-do below is for the January Phase 1 work, with the app's commit prefix.

How to read it: **BLOCKING** = a write action reachable without a guard, a `@policy` built but
not checked in a write action, or a guard that contradicts a plan's matrix. **LISTED** = reported,
not blocking (a refused persona with no spec, a guest-readable action to confirm, anything else
that looked wrong). The subagents' full tables (every action, guard, allowed and refused
personas, specs) are summarised here; rerun the auditor with `app <Name>` for the full report.

## Summary

| App | Actions checked | Write actions | BLOCKING | Refused-persona specs missing | Matrix compared |
|---|---|---|---|---|---|
| Chronicle (`Blog_Posts`, incl. shared comments, likes) | 36 | 19 | 0 | 46 | no (`archive/App_-_Blog_Posts.md` has prose rules only) |
| Cookbook (`Recipes`) | 40 | 16 | 0 | 28 | no (`archive/Cookbook_App.md` has no matrix section) |
| Dossier (`Dossier`) | 151 | 67 | 0 | 117 (actions) | `active/Dossier_App.md` |
| Occasions (`Event_Tracker`) | 43 | 19 | 0 | 15 | no matrix |
| Core (`Main`, run 2026-12-15 on `115ab74`) | 59 | 28 | 0 | 49 | no matrix (judged against CLAUDE.md) |
| **Total** | **329** | **149** | **0** | **255** ¹ | |

¹ Counted slightly differently per run: Chronicle counted missing persona groups (46 across 27
actions), Dossier counted actions with any refused group missing; Cookbook and Occasions are close
to one per action. Use each app's number as its own baseline for the January before/after.

Core controllers (sessions, registrations, passwords, settings, left nav, contacts, guide pages
and images, landing pages, system admin, the Authentication concern) were audited separately on
2026-12-15, after PR #161 merged: see **Core (`Main`)** below. Comments and likes are counted under
Chronicle.

## Site-wide (`Main`)

1. **Pending and suspended users can sign in and act like Uno User.** `SessionsController#create`
   (`app/controllers/sessions_controller.rb:10`) only calls `User.authenticate_by`; nothing checks
   `User#status`. A restored session isn't checked either (`Authentication#find_session_by_cookie`,
   `app/controllers/concerns/authentication.rb:34-36`), and suspending a user
   (`SystemAdmin::UsersController#suspend`) leaves their sessions in place. Every app's
   "signed-in" actions (comments, reactions, mutes, settings, and content creation if the role is
   raised) are open to Pat Pending and Sue Suspended. Found while building the auditor, confirmed
   by every app run and by the feature-plan defect eval, which wrote it up as a Defect.
   **To-do (`Main: fix:`):** refuse non-active users at sign-in and on session restore, end
   sessions on suspend; specs as Pat Pending and Sue Suspended first.
2. **Reference-data `create` ignores AppPermission, `update`/`destroy` honour it.** Every
   reference-data controller (cuisines, food types, languages, event types, social media
   platforms, blog categories) guards `new`/`create` with `require_admin`
   (`current_user&.can_administer?`) but `edit`/`update`/`destroy` with `Policy`, which reads the
   app's override. A content creator with an override can edit and delete reference data but not
   add it, and an admin whose override revokes update can still create. The controllers' own
   header comments say "admins (or a … AppPermission override) can change". **To-do (per app):**
   decide which is meant, then make `create` use `Policy.new(current_user, :<app>).can_create?`
   (as `Dossier::ReferenceDataController#require_create_access` already does) or fix the comments.
3. **Imports and exports check the role only.** `require_can_export` (`User#can_export?`) gates
   import and export in Occasions, Chronicle and Cookbook, so an AppPermission override that
   revokes `can_create` doesn't stop a content creator importing. **To-do (per app):** confirm
   whether overrides should apply.

## Occasions (`Event_Tracker`)

BLOCKING: none. Every write is guarded (`@policy.can_*?` checked with a return, `require_admin`,
`require_can_export`, or scoped to the user for mutes). The findings that matter before going
public are **read leaks through views**, which the action-level checks don't cover:

| # | Finding | Where | To-do |
|---|---|---|---|
| O1 | Event lists show every person on an event (name, thumbnail) with no classification check, on public pages, so Gary sees restricted people on unrestricted events | `app/views/events/index.html.erb:117`, `by_day.html.erb:81`, `by_week.html.erb:81`, `by_month.html.erb:75` | `Event_Tracker: fix:` scope `event.people` to what the viewer can read |
| O2 | Event show lists all `@event.people` with links, no per-person `can_read?` | `app/views/events/show.html.erb:58` | same as O1 |
| O3 | Person show lists all `@person.events` (titles, images, co-people) with no per-event `can_read?` | `app/views/people/show.html.erb:69`, `:103` | scope to readable events |
| O4 | The event form's people picker lists every Person, so any signed-in user (all can open `events#new`) sees other users' restricted people | `app/views/events/_form.html.erb:31` | scope the picker to readable (or own) people |
| O5 | `person_ids: []` is permitted with no check, so a creator can attach another user's restricted person to their own public event (which then leaks through O1/O2) | `app/controllers/events_controller.rb:205` | check `can_read?` per person on create/update |
| O6 | Import matches existing events and people site-wide by name and adds people to **other users'** events, with no `can_update?` | `app/services/import_service.rb:58-61`, `:83` | match only the importer's own records (or readable ones) |
| O7 | `mute`/`unmute` find the record by slug without `can_read?` and echo its title/name, so a guessed slug confirms a restricted record exists | `events_controller.rb:126-133`, `people_controller.rb:104-111` | check `can_read?` first |
| O8 | `events#new` and `people#new` show the form to every signed-in user; `create` refuses non-creators | `events_controller.rb:72`, `people_controller.rb:47` | guard `new` like `create` |

Refused-persona specs missing (15): `events#create` (Gary, app users), `events#new` (Gary),
`events#show` and `people#show` (signed-in non-owner, non-contact on restricted/contacts),
`events#update`/`#destroy` (Chris), `people#create` (app users), `people#edit` (app users),
`people#update` (Chris, app users), `event_types#new`/`#create` and
`social_media_platforms#new`/`#create` (app users).

Guest-readable, to confirm: events index/show/by_day/by_week/by_month, people index/show,
event_types index/show, social_media_platforms index/show, people_events filter (all scoped by
classification except the reference data, which has none).

## Cookbook (`Recipes`)

BLOCKING: none. Recipes use `require_create_access` / `require_write_access` /
`require_delete_access` / `require_admin` before-actions; `show` and `pdf` check `can_read?`;
the browse, filter and find pages use `visible_recipes_scope`.

| # | Finding | Where | To-do |
|---|---|---|---|
| C1 | A soft-deleted recipe can still be edited, published and unpublished by its owner (`set_recipe` finds deleted recipes; `can_update?`/`can_delete?` don't check `deleted_at`), and deleting it again re-stamps `deleted_at`, pushing back the 30-day purge | `app/controllers/recipes_controller.rb:12`, `:125`, `:159`; `app/models/policy.rb:51-65` | `Recipes: fix:` refuse writes on deleted recipes (admins restore first) |
| C2 | Reference data `create` ignores the Cookbook override (site-wide item 2) | `cuisines_controller.rb:67`, `food_types_controller.rb:67`, `languages_controller.rb` `require_admin` | see site-wide 2 |

Refused-persona specs missing (28), mostly the same pattern: no spec signs in as an app user
(Uno) to be refused on recipes `publish`, `unpublish`, `restore`, `deleted`, `create`, `edit`,
`update`, `destroy`, `show` (restricted), `pdf`; no refused `POST`/`PATCH` spec for any persona on
the reference data's `create`/`update` (only the `new`/`edit` page visits and missing buttons are
tested); no Gary spec for `convert_format`, `recipe_exports#csv`/`#pdfs`, `recipes#update`,
`#restore`, `#publish`. **To-do (`Recipes: test:`):** one request spec per controller with the
refused personas, like the eval fixture `.claude/skills/feature-plan/evals/_fixtures/cuisines_permissions_spec.rb`.

Guest-readable, to confirm: recipes show, pdf, filter, browse_by_cuisine, browse_by_food_type,
find_by_ingredients; cuisines, food_types, languages index/show.

## Chronicle (`Blog_Posts`, plus the shared comments and likes)

BLOCKING: none. Posts use `require_create_access` / `require_write_access` /
`require_delete_access` / `require_admin`; `show` and `pdf` check `can_read?`; lists use
`visible_blog_posts_scope`; comments and likes check `can_read?` on the post or recipe first.
Comments and likes were audited once here, for both their Chronicle and Cookbook routes.

| # | Finding | Where | To-do |
|---|---|---|---|
| B1 | A reply can be attached to a comment on **another** post: `resolve_parent` does `Comment.find(parent_id)` without checking it belongs to `@commentable`, and replies render under the parent's thread, so a reader of post A can post into post B's thread (B may be one they can't read) | `app/controllers/comments_controller.rb:14`, `:66-70`; `app/views/shared/_comments_panel.html.erb:15` | `Blog_Posts: fix:` find the parent within `@commentable.comments` |
| B2 | A soft-deleted post can still be edited, published, unpublished and re-deleted by its owner or co-author (`set_blog_post` finds discarded posts; `can_update?`/`can_delete?` don't check `deleted_at`). Same pattern as Cookbook C1 | `app/controllers/blog_posts_controller.rb:11-14`, `:151-152`; `app/models/policy.rb:51-65` | `Main: fix:` in `Policy` (covers both apps), or per controller |
| B3 | A `blog_posts` AppPermission with `can_update`/`can_delete` returns before the ownership check, so it grants those rights on **every** user's posts, not just the user's own | `app/models/policy.rb:54-56`, `:62-64` | `Main:` decide whether an override means "own records" or "all records" (affects every app) |
| B4 | `comments#update`/`#destroy` check ownership only, not `can_read?` on the post: a commenter can still edit after the post becomes restricted, a draft or deleted | `comments_controller.rb:5`, `:58-61` | decide; probably also require `can_read?` |
| B5 | Reference data `create` ignores the override (site-wide item 2) | `app/controllers/blog_categories_controller.rb:8`, `:64-68` | see site-wide 2 |
| B6 | The plan's prose differs from the code: app_user co-authors can't edit or delete a post (the doc says either author can), and admins can edit or delete any comment (the doc says only its author sees the buttons) | `archive/App_-_Blog_Posts.md:77`, `:81`, `:115`; `policy.rb:69-72`; `comments_controller.rb:59` | confirm which is meant |
| B7 | The only allowed-case spec for `comments#update` is `xit` (switched off) | `spec/features/blog_posts/comment_blog_post_spec.rb:168` | `Blog_Posts: test:` turn it back on |

Refused-persona specs missing (46, across 27 actions): the usual gaps are no app-user (Uno)
refusal and no refused `POST`/`PATCH` (only page visits and missing buttons), on posts
`publish`, `unpublish`, `restore`, `convert_format`, `deleted`, `create`, `edit`, `show`, `update`,
`destroy`; categories `create`, `new`, `update`; exports `csv`, `pdfs`, `full`; imports `create`,
`template`; comments `create`, `update`, `destroy`; likes `create`/`destroy` on posts (app users)
and recipes (Gary, content creators). **To-do (`Blog_Posts: test:`):** request specs per
controller, like the Cookbook to-do.

Guest-readable, to confirm: blog posts index, show, filter, pdf; blog categories index, show.

## Dossier (`Dossier`)

Compared with the matrix in `active/Dossier_App.md` (lines 252-267, marked "Proposal — confirm in
Q-D2"); blank cells were read as "not stated", not ✘, so no kind 3 finding. BLOCKING: none. Every
personal action is behind dossier access (`Policy.new(current_user, :dossier).can_create?`) and
loads the signed-in user's own data, or checks `can_read?` / `can_update?` / `can_delete?` on the
record with a return; colleague, partner and staff forms also require owner or admin and a record
that isn't deleted. Every Dossier record is created `restricted` and no form changes that, so in
practice only the owner, Adam and Sam can read one.

| # | Finding | Where | To-do |
|---|---|---|---|
| D1 | The matrix says only admins restore soft-deleted records; the code lets the owning content creator restore too | `engagements_controller.rb:89`, `assignments_controller.rb:82`, `achievements_controller.rb:89`, `contributions_controller.rb:78` | `Dossier: docs:` or `fix:` decide, then align matrix or code |
| D2 | The matrix lists Organisation under admin-only reference data, but content creators may create Organisations and Skills (by design, `content_creators_can_create`) | `organisations_controller.rb:3`, `skills_controller.rb:3` | update the matrix |
| D3 | Admins can change and delete any user's Dossier records (Policy's admin branch); the matrix only has rows for own data and "view another user's dossier". And there is no route for an admin to see another user's Profile, Master CV, Timeline, Experience or Skills pages, which the matrix gives them | `policy.rb:56`, `:64`, `:71`; `profiles_controller.rb:35`, `master_cvs_controller.rb:27` | decide what admins may do with someone else's CV data before go-live |
| D4 | The owner can still change a soft-deleted Achievement, Engagement or Credential by a direct request (Assignments and Contributions do check) | `achievements_controller.rb:55`, `engagements_controller.rb:67`, `credentials_controller.rb:63` | same fix as B2/C1 |
| D5 | If classification ever becomes editable, `can_read?` returns true for `unrestricted`, so every signed-in user (Pat and Sue included) could read that user's engagements, assignments, achievements, credentials, contributions and CV variants | `policy.rb:27-28`; defaults in `db/structure.sql` | note for Phase 2's public portfolio (Block 11) |
| D6 | A `dossier` AppPermission override replaces the role rule entirely: `can_update`/`can_delete` lets that user change every user's Dossier records and all reference data; `can_create` lets an app user into the whole app | `policy.rb:45-46`, `:54-55`, `:62-63`, `:106` | same decision as B3 |
| D7 | An admin updating another user's Credential clears its Engagement/Assignment links (`assign_links` looks them up in the admin's own records) | `credentials_controller.rb:99-103` | `Dossier: fix:` resolve against the credential's owner |
| D8 | A non-admin import creates the "Uncategorised" Skill Category, which is admin-only in the UI | `app/services/dossier/import.rb:133` | confirm it's fine |

Refused-persona specs missing: 117 actions. The biggest gaps: no Gary spec on most personal
pages (cv_variants, credentials, master CV docx/show, experience, periods); no app-user refusal on
member actions of engagements, assignments, achievements and contributions; nothing refused on
`create`/`update`/`destroy` for colleagues, staff members, assignment partners and engagement
colleagues; reference data never POSTs `create` as a non-admin (32 gaps across 8 controllers).
**To-do (`Dossier: test:`):** one request spec per controller with Gary, Uno and Chris refused.

Guest-readable, matrix silent (16): index and show of credential types, employment types,
industries, locations, organisations, roles, skill categories and skills. Their show pages list
only the signed-in user's own records, so nothing of another user is exposed.

## Core (`Main`)

Run on 2026-12-15 on `main` at `115ab74`, with `app Core`. BLOCKING: none. Every write is guarded:
sign-in for settings, left nav and contacts (always scoped to `Current.user` / `Current.session`);
party checks for contacts (`authorize_recipient!`, `authorize_participant!`); `require_admin` plus
`@policy.can_*?` with a return for guide pages; `require_system_admin!` for the system admin
namespace (Adam refused). No mass assignment: sign-up and settings permit no `role` or `status`.
The findings that matter before going public are about **account status and the system admin's
own account**:

| # | Finding | Where | To-do |
|---|---|---|---|
| K1 | Pending and suspended users can sign in, keep a restored session, and reset their password and then sign in; a new sign-up (pending) can sign in at once. Opens every signed-in action to Pat and Sue (site-wide 1, now confirmed for Core: sessions#destroy, 14 settings actions, left nav, contacts). A suspended user can also register again under another email; a rejected user under the same one | `sessions_controller.rb:10`, `concerns/authentication.rb:30-35`, `passwords_controller.rb:11`, `registrations_controller.rb:11` | `Main: fix:` refuse non-active users at sign-in, session resume and password reset; specs as Pat and Sue first |
| K2 | Suspending a user (system admin or self-delete in Settings) doesn't end their other sessions, so they stay signed in. Only reject and password reset end every session | `system_admin/users_controller.rb:32`, `settings_controller.rb:47-48` | `Main: fix:` destroy all sessions on suspend |
| K3 | Sam can change his own role, suspend and reject himself; nothing protects the last system_admin. The view hides some buttons, the controller doesn't | `system_admin/users_controller.rb:23-47`; `views/system_admin/users/show.html.erb:63-85`, `:125` | `Main: fix:` refuse self and last-system_admin changes in the controller |
| K4 | Reject destroys a user of any status (the button only shows for pending). A user who owns content can't be destroyed: `blog_posts`, `recipes`, events, people, comments, likes have no `dependent:` and the 22 foreign keys to `users` have no ON DELETE, so it raises | `system_admin/users_controller.rb:23-28`; `user.rb:6-23`; `db/structure.sql` | `Main: fix:` reject only pending users |
| K5 | Approve and reactivate don't check the current status: reactivating a pending user approves them without the approval email | `system_admin/users_controller.rb:16-21`, `:37-41` | `Main: fix:` check the status first |
| K6 | Sign-up has no rate limit (sign-in and password reset allow 10 per 3 minutes) | `registrations_controller.rb:3` | `Main: feat:` rate limit sign-up |
| K7 | Settings changes the email address without the current password (with a stolen session, a password reset then goes to the new address); changing the password leaves other sessions alive | `settings_controller.rb:13-33` | `Main: fix:` ask for the current password; end other sessions |
| K8 | A contact request can target any user id, including pending users that search hides; the two flash messages show which ids exist | `contacts_controller.rb:39`, `:100` | `Main: fix:` look up only active users |
| K9 | Production has `config.hosts` and `force_ssl`/`assume_ssl` commented out; `after_authentication_url` replays a stored `request.url` built from the Host header (not tested whether exploitable) | `config/environments/production.rb:28-31`, `:83`; `concerns/authentication.rb:39-45` | `Main: chore:` set hosts and SSL with the PROD deployment |
| K10 | `resource :session` and `resources :passwords` route actions that don't exist (404); `pages#settings` has a template and no route | `config/routes.rb:3`, `:8`; `pages_controller.rb:26-27` | `Main: chore:` add `only:`, drop the dead page |
| K11 | Guide images: only the `system_admin` folder is restricted, so `admin` images are public, as are `admin` section guide pages (guide pages have no draft state; the support flags are labels, not access control) | `guide_images_controller.rb:31-33`; `guide_page.rb:68` | confirm that's meant |

Navigable writes the requester's own Session row on GET (`concerns/navigable.rb:25-26`); harmless,
noted for completeness. Open redirect: `return_to` accepts relative paths only.

Refused-persona specs missing: 49. Gary on the 8 settings write actions and on contacts search
and create; Gary, CC and admin on contacts confirm and destroy; app user, Gary and CC across guide
page new/create/edit/update and system_admin-section show and images; and on system admin, every
role but Sam for approve, suspend, reactivate, reject and role (19), plus CC on index and CC and
Adam on show. No spec signs in a pending or suspended user anywhere. **To-do (`Main: test:`):** one
request spec per controller, starting with system admin and settings.

Public GETs to confirm: sign-in, sign-up, password new/edit (token), guide pages index/show (all
sections but system_admin), guide images, and the home, about, contact, app landing and user guide
pages.

## January to-do list (in priority order)

1. `Main: fix:` pending and suspended users can sign in, and suspending doesn't end sessions (site-wide 1, K1, K2). Highest risk once sign-up is open.
2. `Event_Tracker: fix:` restricted people shown on public event pages and in the form picker; attaching others' people; import changing others' events (O1–O6).
3. `Blog_Posts: fix:` replies attached to another post's thread (B1).
4. `Main: fix:` writes on soft-deleted records (B2, C1, D4), best fixed once in `Policy`.
5. `Main:` decide what an AppPermission override grants (own vs all records, create vs update) (B3, D6, site-wide 2 and 3), then align the reference-data controllers.
6. `Dossier:` decide admin rights on other users' CV data, and update the matrix (D1–D3).
7. `Event_Tracker: fix:` guard `new` like `create`, `can_read?` before mute (O7, O8); `Dossier: fix:` D7.
8. `<App>: test:` refused-persona request specs per controller (206 gaps), starting with the write actions.
9. `Main: fix:` system admin can't change, suspend or reject themselves or the last system admin; reject only pending users; check status on approve/reactivate (K3–K5).
10. `Main:` rate limit sign-up, current password to change email, contacts only to active users (K6–K8).
11. `Main: chore:` production `config.hosts` and SSL with the PROD deployment; route only existing session/password actions (K9, K10). Confirm public guide images and pages (K11).
12. `Main: test:` Core refused-persona specs (49 gaps), system admin and settings first.

