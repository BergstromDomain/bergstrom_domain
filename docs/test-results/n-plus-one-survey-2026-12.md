# N+1 survey, December 2026 (go-live check)

Run on 2026-12-16 with the `n-plus-one-hunter` subagent (step 3e), scope `app <Name>`, one app at a
time, on branch `feature/claude-n-plus-one-hunter` @ `e4b8558`. That branch changes no app code, so
this is the code on `main` at `2a35cec` (PR #167). **Report only: nothing was fixed in this step.**
Each to-do below is for the January Phase 1 work, with the app's commit prefix.

How it was done: for each app the hunter ran every request and non-JS feature spec that loads the
app's pages in Bullet report mode (`BULLET_REPORT=tmp/n_plus_one/<run>.jsonl`, PR #167). Where no
spec loaded a page with two or more records, it wrote a scratch probe spec under `tmp/n_plus_one/`
(git-ignored, not part of the suite) so that Bullet could see the page. JS feature specs don't
count: their requests run in Puma's thread, outside report mode.

How to read it:

* **CONFIRMED**: reproduced on this checkout, with the spec or probe example and the warning.
* **FALSE ALARM**: an AVOID that another caller of the same query needs, or that only fires when
  nothing is rendered (a redirect, an empty result, a SQL parse error). Never remove these `includes`.
* **NOT REPRODUCED**: ran with 2+ records, and Bullet stayed silent.
* **NOT PROVEN**: no run with 2+ records. Never read as clean.
* **Unguarded list page**: a page that renders a collection and has no example in
  `spec/requests/eager_loading_spec.rb`.

The hunter's full reports (every page, the evidence lines and the guard code) were not committed.
Rerun `n-plus-one-hunter` with `app <Name>` to get them again.

## Summary

| App (prefix) | Pages checked | CONFIRMED call sites | FALSE ALARM | NOT PROVEN pages | Unguarded list pages | Run |
|---|---|---|---|---|---|---|
| Occasions (`Event_Tracker`) | 17 | 1 (on a PATCH) + 1 query Bullet can't see | 3 | 0 | 11 | 569 examples, 2.0 min |
| Chronicle (`Blog_Posts`) | 12 | 8 (2 in the shared comments panel) | 4 | 2 | 8 | 261 examples, 0.7 min |
| Cookbook (`Recipes`) | 17 | 3 (1 is the shared comments panel) | 0 | 3 | 7 | 332 examples, 1.3 min |
| Dossier (`Dossier`) | 48 | 0 (1 COUNTER_CACHE hint) | 10 | 0 | 10 | 622 examples, 2.2 min |
| **Total** | **94** | **11 distinct fixes** (see the to-do list) | **17** | **5** | **36** | |

Every run ended with 0 failing examples. Dossier, the app with the most guards (most of
`eager_loading_spec.rb`), had no N+1 at all: every Dossier warning was an AVOID on a redirect or
empty path.

**The four real dev-log traces** in `docs/test-results/EagerLoading.md` (Nik's notes, untracked)
all match survey results: the two ActiveStorage AVOIDs on Browse Blog Posts (Chronicle 6), the
comments panel USE on Show Blog Post (Site-wide 1), and the Filter Blog Posts SQL parse-error AVOID,
which is a FALSE ALARM.

## Site-wide (`Main`, or the app that ships it first)

1. **CONFIRMED: the shared comments panel loads each comment's body and each commenter's photo
   one by one.** `app/views/shared/_comments_panel.html.erb:13`
   `commentable.comments.threads_ordered.includes(:user, replies: :user)`.
   * USE `Comment => [:rich_text_body]` (body at `comments/_comment.html.erb:28`).
   * USE `User => [:profile_image_attachment]` (`_comment.html.erb:9`). Only shows with 2+
     different commenters, which no tracked spec has, so only the probes found it.
   * Pages: Show Blog Post and Show Recipe (`blog_posts/show.html.erb:85`,
     `recipes/show.html.erb:144`). One change fixes both apps:
     `includes(:rich_text_body, user: { profile_image_attachment: :blob }, replies: [ :rich_text_body, { user: { profile_image_attachment: :blob } } ])`.
   * Guard: Show Blog Post and Show Recipe with 2 threads by 2 commenters who have profile images,
     a reply on each. Do it once as a guest too.

## Occasions (`Event_Tracker`)

All 17 GET pages ran with 2+ records: 15 NOT REPRODUCED. Guards exist only for Filter and Download
(`eager_loading_spec.rb:90`, `:655`).

1. **CONFIRMED, but not a query fix: PATCH /people/:id when a social media row's platform changes.**
   USE `PersonSocialMediaAccount => [:social_media_platform]`, from the required `belongs_to` check
   in `person_social_media_account.rb:4` during nested-attributes save
   (`people_controller.rb:82`). A preload only moves the warning to an AVOID on every normal save,
   and the query count stays the same. Options: accept it, or add a reviewed safelist entry (which
   would also hide a real N+1 on that association later). **Needs your decision.**
2. **Not visible to Bullet: People (`/people`) runs one events query per person.**
   `people/index.html.erb:90` `person.events.includes(:event_type).map(&:event_type).uniq` builds a
   new relation for each row (probe: 2 people = 2 queries, 4 people = 4). A `without_n_plus_one_queries`
   guard can't catch it; the fix belongs in the `@people` query (`people_controller.rb:242-243`), and
   the guard should count queries.
3. FALSE ALARMs (keep the `includes`): `Event => [:event_type]` on Edit An Event (`set_event`,
   `events_controller.rb:187-188`, needed by Show); `Event => [:event_type, :image_attachment]` and
   `Person => [:image_attachment]` on redirects, mute, unmute and delete paths.

Unguarded list pages (11): Events, Events By Day, By Week and By Month, People, Show Person, Edit A
Person (social media rows), Event Types, Social Media Platforms, the People and Events CSV, the
Import Template.

## Chronicle (`Blog_Posts`)

1. Comments panel: see Site-wide 1.
2. **CONFIRMED: the single-post PDF loads each comment's body.** `blog_posts/pdf.html.erb:103` has
   its own copy of the comments query, also used for every post in the Download PDFs zip. Proposal:
   `includes(:rich_text_body, :user, replies: [ :rich_text_body, :user ])`.
3. **CONFIRMED: Download PDFs loads each post's authors, likes and image.** USE `BlogPost =>
   [:authors]`, `[:likes]`, `[:blog_image_attachment]` (`pdf.html.erb:78`, `:83-85`, `:91`). Query:
   `compute_filtered_blog_posts` (`blog_post_filterable.rb:17`) called with no extras from
   `blog_exports_controller.rb:26`. Proposal: `compute_filtered_blog_posts(includes: [ :authors, :likes, { blog_image_attachment: :blob } ])`.
4. **CONFIRMED: Full Export loads each post's image.** Same query from `blog_exports_controller.rb:41`
   (`blog_post_full_export_service.rb:55-56`). Proposal: `includes: [ { blog_image_attachment: :blob } ]`.
5. **CONFIRMED: Deleted Posts loads each post's authors.** `blog_posts_controller.rb:109`
   `BlogPost.discarded.order(deleted_at: :desc)` → `BlogPost.discarded.includes(:authors).order(deleted_at: :desc)`.
   Also reproduced by the tracked `deleted_blog_posts_spec.rb:92`.
6. **CONFIRMED (AVOID): Browse Blog Posts preloads image variant records it never reads.**
   `blog_posts_controller.rb:21` `.with_attached_blog_image` preloads `blob: { variant_records, preview_image_attachment }`
   in Rails 8.1; the card only builds a `variant(:thumbnail)` URL. Proposal: `includes(:user, :blog_category, :likes, blog_image_attachment: :blob)`,
   the same shape as Filter and Browse Recipes. Only shows with 2+ posts that have images; the
   existing guard (`eager_loading_spec.rb:23`) has none.
7. FALSE ALARMs (keep the `includes`): Filter Blog Posts' AVOIDs on `user.profile_image_attachment`,
   `blog_image_attachment` and `[:blog_category, :likes, :blog_image_attachment]`, and Download Blog
   Posts' `blog_category`, all only when the result is empty or the SQL query doesn't parse.
8. NOT PROVEN: Edit Blog Post's co-author list (only 1 contact in the specs) and Show Blog Category
   (one record, nothing to batch). Write the guard first; if it passes, keep it.

Unguarded list pages (8): Show Blog Post (comments), the post PDF (comments), Deleted Posts, Edit
Blog Post (co-authors), Blog Categories, the CSV, PDFs and Full Export downloads.

## Cookbook (`Recipes`)

1. Comments panel on Show Recipe: see Site-wide 1. Also reproduced by the tracked
   `comment_recipe_spec.rb:49`.
2. **CONFIRMED: the recipe PDF loads each section's ingredients.** USE `IngredientSection =>
   [:ingredients]` at `recipes/pdf.html.erb:83`; `RecipesController#pdf` (`:70`) never calls
   `preload_ingredients`. Proposal: call it after the `can_read?` check. The Download PDFs zip
   already preloads them (`recipe_exports_controller.rb:30`).
3. **CONFIRMED (AVOID, denied path only): Edit A Recipe preloads sections before the access check.**
   `before_action :preload_ingredients` (`recipes_controller.rb:13`) runs before
   `require_write_access` (`:15`), so a refused editor's redirect loads them for nothing. Proposal:
   move the line below `require_write_access`. Reproduced by `edit_recipe_spec.rb:87`, `:96`, `:103`.
4. NOT PROVEN: Show Cuisine, Food Type and Language (one record each, nothing to batch). One guest
   guard example can cover all three plus their indexes.
5. Earlier traces now STALE: Browse Recipes `Recipe => [:likes]` (`:likes` is in the query at
   `recipes_controller.rb:151-152`).

Unguarded list pages (7): Show Recipe (comments), the recipe PDF (sections), Browse Recipes By Food
Type, Deleted Recipes, Cuisines, Food Types, Languages.

## Dossier (`Dossier`)

No USE warning from any Dossier page. 84 AVOID lines, all FALSE ALARMs in 10 groups: each comes from a
`set_*` or report query that the rendered page needs, fired on a redirect (another creator, a deleted
record), an empty state, or a CV variant whose selection leaves the loaded records out
(`cv_document.rb:67`, `:82`, `:96-100`; an after-`select` Preloader, as `cv_document.rb:69` does, would
quiet them but isn't needed).

1. **COUNTER_CACHE hint: Deleted Assignments.** `deleted.html.erb:40`
   `assignment.all_achievements.count { |a| a.deleted_at.nil? }` on a preloaded association.
   `without_n_plus_one_queries` raises on it, so its guard is red until that line changes (for
   example `.select { … }.size` or `.reject(&:deleted_at).size`). Not a query per row.
2. Earlier gap closed: Show Achievement with vendor-named Skills ran silent (probe with 2 vendors ×
   2 Skills), so `Skill#display_name` doesn't need `preload_vendors` there today.

Unguarded list pages (10): Deleted Engagements, Deleted Assignments, Deleted Contributions, Show
Achievement (Skills list), Credential Types, Employment Types, Industries, Locations, Show Location,
Roles. Also unguarded, not list pages: Merge A Skill, the Dossier page, Profile, Show Credential
Type, the two file downloads. The hunter wrote and ran 7 guard examples for these; 6 pass today and
1 (Deleted Assignments) is red on the COUNTER_CACHE hint.

## To-do for January (Phase 1 of each app)

Fix each spec-first: add the guard example, see it fail with `Bullet::Notification::UnoptimizedQueryError`,
make the change, see it pass, then rerun the hunter with scope `traces` on the same call site.

| # | Prefix | Fix | Guard |
|---|---|---|---|
| 1 | `Main` (or the first of Blog_Posts/Recipes) | Comments panel preload (Site-wide 1) | Show Blog Post + Show Recipe, 2 commenters with photos, signed in and guest |
| 2 | `Blog_Posts` | Post PDF comment query (Chronicle 2) | Guest, post PDF with 2 threads + replies |
| 3 | `Blog_Posts` | Download PDFs and Full Export includes (Chronicle 3, 4) | CSV, PDFs and Full downloads with 2 imaged, liked posts |
| 4 | `Blog_Posts` | Deleted Posts `includes(:authors)` (Chronicle 5) | 2 deleted posts |
| 5 | `Blog_Posts` | Browse `blog_image_attachment: :blob` instead of `with_attached_blog_image` (Chronicle 6) | Browse with 2 imaged posts |
| 6 | `Recipes` | Recipe PDF `preload_ingredients` (Cookbook 2) | Guest, recipe PDF with 2 sections |
| 7 | `Recipes` | Move `preload_ingredients` after `require_write_access` (Cookbook 3) | Refused editor, expect redirect, no AVOID |
| 8 | `Event_Tracker` | People list's per-person events query (Occasions 2) | Query count, not Bullet |
| 9 | `Event_Tracker` | Decide: accept or safelist the PATCH people social media warning (Occasions 1) | Edit + save the form with 2 rows |
| 10 | `Dossier` | Deleted Assignments `.count` hint (Dossier 1) | Deleted Assignments guard (written, red today) |
| 11 | each app | Guards for the 36 unguarded list pages (2+ records; keep them if they pass) | One example per page group |

## Bullet in the whole suite (decision 3)

The first full report-mode run (PR #167: request + non-JS feature specs, 1866 examples) recorded
132 warnings in 88 examples across 32 files: 120 AVOID, 12 USE. So turning on `Bullet.raise = true`
for the whole suite today would fail **88 examples**. Only 7 of those have a USE: 2 are deliberate
(the Negative Path example and `bullet_report_spec.rb`) and 5 are the Chronicle findings above
(Deleted Posts, Download PDFs and Full Export). The other 81 fail only on AVOIDs, which this survey
found are almost all redirect or empty-result FALSE ALARMs.

Recommendation: keep report mode. After the January fixes, if suite-wide raising is still wanted,
raise on USE only (`Bullet.unused_eager_loading_enable = false` in that mode), which would fail 0
examples. Count recorded in the Bullet to-do in `BergstromDomain_ToDo.md`.

## Measure it (for the Dossier R)

* Now: 11 distinct fixes across 3 apps (0 in Dossier), 36 unguarded list pages.
* After the January fixes: rerun this survey (`app <Name>` × 4) and fill in the same table.
* Query counts before and after, with 20 records, for one or two of the CONFIRMED pages (Show Blog
  Post with comments, Download PDFs): not measured yet.

## Follow-up 2026-12-24 (Snag #6, feature/main-n-plus-one)

A new BULLET_REPORT run (2522 request and non-JS feature examples) found 169 warnings: 157 AVOID and 12
USE. Eleven USEs were real and new since this survey: Deleted Blog Posts (authors), the Blog Post PDF and
full exports (authors, reactions, images) and a person's social media accounts on update (platforms). All
were fixed with guard examples, and the 12th is the guard spec's own deliberate N+1. The suite now raises on
USE in every request and non-JS feature spec (`BulletSuiteGuard`, spec/support/bullet_helpers.rb): 2533
examples, 0 failures. AVOID stays opt-in, as decided above.
