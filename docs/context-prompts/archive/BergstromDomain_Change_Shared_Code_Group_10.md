# CHANGE

* Title: Core Snags group 10: a duplicate name saved at the same moment gets "has already been taken"; comments load their authors' images together; the migration's duplicate guard is specced
* App: Main
* Source: Review: silent-failure-hunter (#150) and pr-test-analyzer (#151), PR #206; n-plus-one-hunter eval run (#170), PR #219
* Changes: PR #206 (commit e137341, case-insensitive unique indexes, Snag #22); `app/views/shared/_comments_panel.html.erb` (Comments generalisation, PR #76)
* Size: Medium: one PR
* Status: Done
* Done in: PR #223

**Done 2026-12-27 (PR #223).** Built as planned; review added the Skill/Skill Category slug fallback to Name and reading the constraint from the ERROR line only. Follow-ups: Snags #177, #178.

A blank `A:` line means "take the default".

---

## Today
* **#150:** the seven reference-data models validate their name (Guide Pages: title) unique ignoring case,
  and since e137341 the database has a unique index on `lower(name)` behind it. Two admins saving "Thai"
  and "thai" at the same moment both pass the validation; the second insert hits the index and raises
  `ActiveRecord::RecordNotUnique`, which nothing rescues, so the admin gets a 500 error page. The same was
  already true for two exact duplicates, and for the other unique columns (`icon`, `code`, `slug`).
  Save paths: `app/controllers/cuisines_controller.rb:26,43`, `blog_categories_controller.rb:23,40`,
  `event_types_controller.rb:24,41`, `food_types_controller.rb:26,43`, `languages_controller.rb:26,43`,
  `social_media_platforms_controller.rb:23,40`, `guide_pages_controller.rb:31,48`; Dossier's shared
  `app/controllers/dossier/reference_data_controller.rb:40,57` has the same gap for its seven
  `Dossier::NamedReferenceData` models (`index_dossier_*_on_lower_name`).
* **#170:** `app/views/shared/_comments_panel.html.erb:13` preloads each comment's user but not the
  user's profile image, which `app/views/comments/_comment.html.erb:9` shows: one image query per
  comment, on Show Blog Post, Show Recipe and Show Snag.
* **#151:** `db/migrate/20261223214041_make_reference_name_indexes_case_insensitive.rb` stops with the
  duplicates named if a table holds two names differing only in case. Nothing tests that it does.

## Wanted
* **#150:** the second admin sees the form again with "Name has already been taken" (or the field the
  index is on), exactly as if the validation had caught it. No 500, nothing saved.
* **#170:** the comments panel loads every author's image in one go, guarded by a spec.
* **#151:** a spec shows the migration refuses case-different duplicates, naming them, and passes a
  clean table.

* **Known limit (review, 2026-12-27):** a clash in friendly_id's slug-history table (`friendly_id_slugs`,
  two renames racing to the same old slug) isn't on the model's own table, so it is still raised (a 500).
  Rare, and the error is visible, not hidden.

## Why
* A 500 on a normal admin action is a silent failure: the admin can't tell whether anything was saved.
* The image N+1 grows with every comment on a popular post.

## What it touches
* Code: a model concern (see Q-B1), included in the seven models and in `Dossier::NamedReferenceData`
  (see Q-B2); `app/views/shared/_comments_panel.html.erb` (the `includes`).
* Permissions: no persona's access changes. The same admins (and content creators where an app lets
  them add reference data) can create and edit as before.
* Specs: new; no existing expectation changes. `spec/requests/eager_loading_spec.rb` gets guards for
  Show Blog Post and Show Recipe with commenters who have profile images, and the Snag case gains them.
* User Guide: none (an admin already sees "has already been taken" for a duplicate).
* Data: none. No migration (the migration spec only reads the existing one).

## PERMISSIONS
No persona's access changes.

## Test cases
See `# TEST DESIGN / ## Group 10` in `BergstromDomain_Core_Snags_Plan.md`.

## Open questions

### ⭐ Q-B1 Where the race is caught
* **Option A:** one model concern (`UniqueRaceSafe`, say) that overrides `save` (not `save!`): it rescues
  `RecordNotUnique`, finds the column from the index name in the error, adds `:taken` to that field and
  returns false. Every controller's existing `if @x.save … else render :new` works unchanged, for every
  unique column (name, icon, code, slug).
* **Option B:** a `rescue ActiveRecord::RecordNotUnique` in each controller's create and update (16
  actions), adding the error by hand.
* **Default:** Option A: one place, no controller changes, and `save!` (imports, seeds) still raises.

A: Option A (Nik, 2026-12-27)

### Q-B2 Dossier's reference data too
* **Option A:** yes, include the concern in `Dossier::NamedReferenceData` as well (seven models, same gap).
* **Option B:** only the seven in the snag; Dossier goes to a new Snag.
* **Default:** Option A: it's one line and the same race.

A: Option A (Nik, 2026-12-27)

### Q-B3 Which message
* **Option A:** the validation's own wording, "has already been taken", on the field (Name, Icon, Code).
* **Option B:** a toast "Someone saved the same name a moment ago, try again."
* **Default:** Option A: the admin sees what they'd have seen a second later anyway.

A: Option A (Nik, 2026-12-27)
