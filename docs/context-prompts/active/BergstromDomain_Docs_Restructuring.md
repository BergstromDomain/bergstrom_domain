# Docs Restructuring: review and recommendations

* **Written:** 2026-12-16, from the working tree on `main` (your uncommitted reorganisation included)
* **Status:** recommendations only, nothing moved yet. Answer the numbered questions at the end, then
  it becomes one PR (`Main: docs:`), before step 3e.
* **Repo is PUBLIC:** every file marked "track" gets a privacy read before it's committed.

Legend: **T** = version controlled today, **U** = untracked, **I** = git-ignored, **D** = deleted in your
working tree. ⚠ = the recommended git status differs from today's.

---

## 1. Folders

### Recommended tree

```
docs/
├── README.md                  index: what lives where (rewrite)
├── AppStatusSummary.md · Claude_Tooling_Summary.md · ship-log.md · defect-log.md (new)
├── blog/                      blog series posts
│   └── prompts/               the prompt each post was written from (new; `docs/prompt` moves here)
├── context-prompts/
│   ├── README.md              naming convention + lifecycle (new)
│   ├── templates/             one template per document kind (section 3)
│   ├── active/                plans being worked on, flat, named <Scope>_<Kind>_<Name>.md
│   └── archive/               finished plans, kept for the why (section 4)
├── design/                    (new) source art and the prompts that made it
│   ├── landing-pages/         <Brand>_Landingpage_Wide.png + App_Landing_Page_Prompts.md
│   └── personas/              Test_User_*.png + Persona_Portrait_Prompts.md
├── private/                   I: CV and career material, never committed
├── reference-data/            CSVs + logos that reference:load reads, per app (nothing else)
├── test-data/images/<brand>/<entity>/
├── test-results/<app>/        UAT rounds, audits, rehearsals (evidence/ stays I)
└── user-guide/<app>/          guide pages + images (guide_pages:load reads them)
```

### Folder by folder

| Folder | Today | Recommendation | Git | Why |
|---|---|---|---|---|
| `docs/` | T | Keep | T | |
| `blog/` | T | Keep, add `prompts/` | T | The `docs/prompt` file is post 3's writing prompt |
| `context-prompts/` | T | Keep (don't rename) | T | 46 references in code comments, skills, evals, hooks and CLAUDE.md; a rename is churn for no gain |
| `context-prompts/templates/` | T | Keep, extend | T | Section 3 |
| `context-prompts/active/` | T + 30 U | Keep, flat, one naming rule | T ⚠ (the U files) | Prefix by scope sorts it by app; subfolders would break the skills' paths |
| `context-prompts/archive/` | T + 9 U | Keep | T ⚠ (the U files) | Section 4 |
| `private/` | I (in your `.gitignore` edit) | Keep | I | Commit the `.gitignore` / `.dockerignore` change in this PR. Optional: delete `bridge_cv/node_modules/` (rebuilt by `npm install`) |
| `private/Dossier/` | I | Keep | I | |
| `reference-data/` | T | Keep, only reference data in it | T | `reference:load` reads it; landing images aren't reference data (move to `design/`) |
| `reference-data/<app>/` for gallery, logbook, meeple, relay, songbook, tasting, verse, voyage, docket | U | Delete once the hero images move | — | They'd be empty; new-app-scaffold creates an app's folder when it has reference data |
| `reference-data/reel/` | empty | **Delete** | — | Empty; "Reel" isn't in any app list |
| `reference-data/dossier/` | T (CSVs) + 60 U (logos, a photo) | Keep for the CSVs; **move the logos and the photo to `private/Dossier/logos/`** | logos I ⚠ | Third-party trademarks, and together they spell out your employment history in a public repo. Dossier logos are skipped for `reference:load` anyway |
| `reference-data/occasions/logos/` | T | Keep | T | Loaded by `reference:load` |
| `test-data/` | T | Keep | T | |
| `test-data/images/event-tracker/` | T | **Rename to `occasions/`** | T | The other folders use the brand (chronicle, cookbook); no code points at this path |
| `test-results/` | T | Keep | T | |
| `test-results/<app>/evidence/` | I | Keep | I | |
| `test-results/cookbook/` | holds only I evidence | Keep | | |
| `user-guide/` | T | Keep as is | T | `guide_pages:load` and the story specs read it |
| `design/` | — | **New** | T | Holds the source art and its prompts (section 4) |

### Additional folders?
Only `design/` (and `blog/prompts/`). Not recommended: a `docs/defects/` folder (defects are plan
docs in `active/`, then the defect log; see 4c) and an ADR folder (the archive and the plan docs'
"Decisions" sections already do that job).

---

## 2. Documents

### Naming rule for `context-prompts/active/` (you've already started it)

`<Scope>_<Kind>_<Name>.md`
* **Scope:** `BergstromDomain` (site-wide), `Claude` (tooling), or the brand: `Occasions`, `Chronicle`,
  `Cookbook`, `Dossier`, `Docket`, …
* **Kind:** `App`, `Feature`, `Change`, `Defect`, `ToDos`, `TestData`, `ReferenceData`, `Plan`, `Review`
* e.g. `Occasions_Feature_Family.md`, `Claude_Plan_Step_3d.md`, `Chronicle_ToDos.md`, `Docket_App.md`.

Exceptions kept as they are: `intent.md` (hook 6 reads it), `Dossier_App.md` (36 references).

### Root of `docs/`

| File | Today | Recommendation | Git |
|---|---|---|---|
| `README.md` | T | Keep, **rewrite** as an index of `docs/` (today it only mentions the blog) | T |
| `AppStatusSummary.md` | T | Keep | T |
| `Claude_Tooling_Summary.md` | T | Keep | T |
| `ship-log.md` | T | Keep; add #164's row (saved at the end of `Step_3d_plan.md`) | T |
| `prompt` | T | **Move** to `blog/prompts/post-03_-_event_types_and_icons.md` (no extension today) | T |
| `UAT_Results.md` | U | Keep where it is (uat-feedback reads it, and never edits it) | U, or T ⚠ (question 6) |

### `context-prompts/` (top level)

| File | Today | Recommendation | Git |
|---|---|---|---|
| `AppNames.md` | T | **Delete**: 5 apps, superseded by `AppStatusSummary.md` and CLAUDE.md | — |
| `README.md` | — | **New**: the naming rule, the lifecycle (active → archive, or delete for defects) and the templates list | T |

### `context-prompts/active/`

Moves already in your working tree (D + U pair, content checked):

| Was (T, now D) | Now (U) | Content | Recommendation |
|---|---|---|---|
| `App_-_Docket.md` | `Docket_App.md` | identical | Keep, track ⚠ |
| `App_-_Gallery.md` | `Gallery_App.md` | **holds Docket's text** (a copy, already wrong in git) | **Delete**, or rewrite from the Gallery illustration prompt (question 3) |
| `Feature_-_Family.md` | `Occasions_Feature_Family.md` | identical | Keep, track ⚠ |
| `Feature_-_Sign_Up.md` | `BergstromDomain_Feature_Sign_Up.md` | identical | Keep, track ⚠ |
| `Feature_-_DORA_Metrics.md` | `BergstromDomain_Feature_DORA_Metrics.md` | identical | Keep, track ⚠ |
| `Deployment_-_PROD_Readiness.md` | `BergstromDomain_Deployment_Readiness.md` | 14 lines edited | Keep, track ⚠; rename `BergstromDomain_Plan_Deployment_Readiness.md` (optional) |
| `Outstanding_ToDos_-_Core.md` | `BergstromDomain_ToDo.md` | edited | Keep, track ⚠; rename `BergstromDomain_ToDos.md` to match `Chronicle_ToDos.md` |
| `BergstomDomain_-_ToDo.md` (a "ToDo Order" list) | — | gone | Delete, if its items are in `BergstromDomain_ToDo.md` (question 4) |
| `Docket_Landingpage_Wide.png` | `reference-data/docket/` | moved | Move on to `design/landing-pages/` |
| `Feature_-_Collapsible_Navbar.md`, `Feature_-_Import_and_Export.md`, `Feature_-_User_Guide.md`, `Test_Data_-_Occasions.md`, `Update_Feature_-_Browse_Blog_Posts.md` | `archive/` | identical | Keep in archive, track ⚠ |
| `Test_Data_-_Chronicle_Posts.md` | `archive/` | edited | Keep in archive, track ⚠ |

The rest of `active/`:

| File | Today | Recommendation | Git |
|---|---|---|---|
| `intent.md` | T | Keep; it still describes step 3c, refresh it when 3e starts | T |
| `Chronicle_ToDos.md`, `Occasions_ToDos.md` | T | Keep | T |
| `Dossier_App.md` | T | Keep | T |
| `BergstromDomain_Feature_ScreenCapture.md` | T | **Archive** (shipped, PR #91) | T |
| `Develop_Skills.md` | U | Keep, rename `Claude_Plan_Develop_Skills.md` | T ⚠ |
| `Step_3a_plan.md` … `Step_3d_plan.md` | U | **Archive** as `Claude_Plan_Step_3a.md` … (3a–3d are done). Move #164's ship-log row out of 3d first | T ⚠ |
| `Logbook_App.md`, `Meeple_App.md`, `Relay_App.md`, `Songbook_App.md`, `Tasting_App.md`, `Verse_App.md`, `Voyage_App.md` | U | **Delete**: each is a byte-for-byte copy of `App_-_TEMPLATE.md`; new-app-scaffold makes the real one | — |
| `App_Landing_Page_Prompts.md` | U | **Keep, move** to `design/landing-pages/App_Landing_Page_Prompts.md`. Its three copies in new-app-scaffold's evals and the skill's path need updating in the same PR | T ⚠ |
| `Dossier_Achievements_STAR.md` | U | Archive (shipped, PR #130) | T ⚠ after privacy read |
| `Dossier_Contributions_and_Professional_Skills.md` | U | Archive (shipped, PRs #121–#127) | T ⚠ after privacy read |
| `Dossier_Credentials.md` | U | Archive if the course import is done (question 5) | T ⚠ after privacy read |
| `Dossier_Organisation_Logos.md` | U | Archive (shipped, PR #131); the logo files go to `private/` | T ⚠ after privacy read |
| `Dossier_Page_Improvements.md` | U | Archive (shipped, PR #134) | T ⚠ after privacy read |
| `Dossier_Skills_Taxonomy.md` | U | Archive (shipped, PRs #116–#118) | T ⚠ after privacy read |
| `Dossier_Timeline_Gaps.md` | U | Archive (shipped, PR #145) | T ⚠ after privacy read |
| `Dossier_Assignment_Review.md`, `Dossier_Engagement_Changes.md` | U | Archive if done (question 5) | T ⚠ after privacy read |
| `dossier_star_export_prompt.md` | U | Move to `private/Dossier/` (it's about your CV data) | I ⚠ |
| `SkillsCategoriesReview.md` | U | Rename `Dossier_Review_Skill_Categories.md`; archive if done (question 5). It points at `docs/tmp/SkillsAndCategories.ods`, which doesn't exist | T ⚠ after privacy read |
| `SkillsCreator.md` | U | Archive as `Claude_Prompt_Test_Case_Design_Skill.md`, without the claude.ai chat link | T ⚠ |
| `UserGuide.md` | U | Archive as `BergstromDomain_Feature_User_Guide_Story.md` (shipped, PR #113) | T ⚠ |
| `UserGuide_Story_Review.md` | U | Delete once its edits are in the story pages, else keep (question 5) | — |

### `context-prompts/archive/` (tracked ones not listed: keep, T)

| File | Today | Recommendation | Git |
|---|---|---|---|
| `Feature_-_Test_Result_Dashboard.md`, `Update_Feature_-_Likes_vs_Reactions.md` | U | Keep | T ⚠ |
| `Test_Results_-_Feature_-_Import_and_Export.md` | U | **Move** to `test-results/chronicle/import-export-2026.md`: it's a UAT record, not a plan | T ⚠ |
| `Categories.ods`, `Review.png`, `Swedish_Cuisine.png` | T | Keep (they back archived plans) | T |

### `reference-data/`

| File | Today | Recommendation | Git |
|---|---|---|---|
| `README.md`, all 11 CSVs, `occasions/logos/*` | T | Keep | T |
| `Reference_Data.ods` | U | Delete if the CSVs are the master (the README says they are), else keep untracked (question 7) | — |
| `<app>/<Brand>_Landingpage_Wide.png` (12; Cookbook and Dossier are T) | 10 U | **Move** to `design/landing-pages/`; update new-app-scaffold's path | T ⚠ (about 19 MB in all; question 2) |
| `dossier/*_logo.*` (57) | U | **Move** to `private/Dossier/logos/` | I ⚠ |
| `dossier/LinkedIn_profile_low_res.jpeg` | U | **Move** to `private/` (your photo) | I ⚠ |
| `docket/All_things_testing_logo.png` | U | Move to `private/Dossier/logos/` (a Dossier organisation, filed under Docket) | I ⚠ |

### `test-data/` and `test-results/`

| File | Today | Recommendation | Git |
|---|---|---|---|
| `images/Test_User_*.png` (10, about 16 MB) | U | **Move** to `design/personas/`, fixing the spelling `Contect` → `Content` | T ⚠ (question 2) |
| `images/chronicle/blog-posts/*.png` (7) | U | Keep | T ⚠ (small; they're the Chronicle test posts' images) |
| `images/cookbook/…`, `images/event-tracker/…` | T | Keep (folder renamed to `occasions/`) | T |
| `test-results/chronicle/round-1.md`, `round-2.md`, `permission-audit-2026-12.md`, `reference-load-2026-12-16.md` | T | Keep | T |
| `test-results/EagerLoading.md` | U | Delete once its Bullet warnings are triaged (it holds local paths and your username) | — |

### `user-guide/`
Everything stays as it is (T).

### Additional documents?
* `docs/README.md` (rewrite) and `context-prompts/README.md` (new): see above.
* `docs/defect-log.md` (new): one row per defect, see 4c.
* `design/personas/Persona_Portrait_Prompts.md` (new): see 4a.
* `Cookbook_ToDos.md` (new, when Cookbook's first loose to-do appears; Dossier keeps its Phase 2 list in `Dossier_App.md`).

---

## 3. Templates

| # | Template | Covers | Status |
|---|---|---|---|
| 1 | `App_-_TEMPLATE.md` | A new app from scratch (new-app-scaffold fills it) | Keep |
| 2 | `Feature_-_TEMPLATE.md` | A new feature in an existing app (feature-plan fills it) | Keep |
| 3 | `Defect_-_TEMPLATE.md` | Defects you find in manual testing **and** defects a subagent finds in review | **Update**: one template with a `Source:` field (`Manual testing` / `Review: <subagent>, PR #N` / later `Defect app`) and a "Review finding" block (file:line, the reviewer's rating). Also fix its stale App list (no Dossier, no Claude) |
| 4 | `Change_-_TEMPLATE.md` | A change to behaviour that's already designed: yours or a reviewer's suggestion | **New**: Source, current behaviour, wanted behaviour, why, what it touches (specs, user guide, permissions) |
| 5 | `Test_Data_-_TEMPLATE.md` | CRUD test data | **Update**: add a persona × Create/List/Show/Edit/Delete grid, so every persona has records to act on |
| 6 | `Reference_Data_-_TEMPLATE.md` | An app's reference data | **New**: model, CSV columns → attributes, key, Yes/No and integer columns, logos, the `ReferenceDataLoader::SOURCES` line and the README row |
| 7 | `Intent_-_TEMPLATE.md` | The current goal, for hook 6 | Keep |
| 8 | `Image_Prompt_-_TEMPLATE.md` | Generated images | **Update**: a `Kind:` field (landing page / persona portrait / placeholder), and the prompt saved beside the image in `design/` |
| 9 | `Plan_-_TEMPLATE.md` | Tooling or cross-cutting steps like the Step 3x plans | **New** (optional): goal, PRs, decisions, done-when, evals |
| 10 | `Blog_Post_-_TEMPLATE.md` | A blog-series post prompt | **New** (optional), built from `docs/prompt` |

Not a template: UAT rounds (uat-feedback has its own round format) and data-import work folders
(the data-import skill defines those).

**Defect app:** a plan doc made with new-app-scaffold Phase 1 (`App_-_TEMPLATE.md`), so it gets a
permissions matrix and blocks. It needs a brand name first (question 1). Until it exists, defects use
template 3 and the defect log.

**Skills to update with the templates:** feature-plan (Defect + Change), uat-feedback (Source field),
ship-block (part 2: the not-fixed review findings become Defect/Change entries or ToDo lines), new-app-scaffold
(landing image path).

---

## 4. Old files

### 4a. Image prompts
* **Landing pages:** `App_Landing_Page_Prompts.md` has every app's prompt. Keep it, beside the
  images, in `design/landing-pages/`.
* **Persona portraits:** I found no persona prompts anywhere in `docs/` (only the images, in
  `test-data/images/Test_User_*.png` and `user-guide/*/images/*_portrait.png`). If they're in a claude.ai
  chat or elsewhere, paste them in and they go in `design/personas/Persona_Portrait_Prompts.md` (question 2).

### 4b. Early prompts and feature plans: is keeping them worth it?
Yes, in `archive/`, tracked. What they hold that nothing else does:
* **The why.** Code and git say what was built; the plan says why, and what was rejected.
* **The blog.** The series documents how the site was built. The plans are its raw material.
* **Your own patterns.** The templates and skills came out of them (`SkillsCreator.md` is the
  origin of test-case-design).

The risk is stale instructions being read as current. Two cheap guards: put a first line on each
archived doc, `> Archived YYYY-MM-DD: built in PR #N. Historical; the code is the truth.`, and have
skills read `archive/` only when asked. Delete only what holds nothing: template copies, duplicates,
`AppNames.md`.

### 4c. Defect documents after the fix
On its own, a fixed defect's document adds little. The fix commit, the regression spec and the PR
body hold the detail, and git history keeps the file. What *is* worth keeping:
* **A defect log** (`docs/defect-log.md`, one row each: date, app, title, source (you / which subagent),
  severity, PR). It costs a line per defect, and it feeds the DORA Metrics feature (change failure rate)
  and shows which reviewer catches what. The Defect app replaces it later.
* **The lesson**, if the root cause was non-obvious: one line in the app's ToDos, a skill's lessons, or memory.

So: when a defect is fixed, write "Fixed in <PR>", add the log row, and delete the document.

---

## 5. Order of work (one PR, after your answers)

1. Branch `docs/restructure` from `main`.
2. Commit your existing moves and the `.gitignore` / `.dockerignore` change, after a privacy read of
   every newly tracked file.
3. The moves, renames and deletes above; update the skills' and evals' paths (new-app-scaffold,
   feature-plan, uat-feedback) and CLAUDE.md where they name a moved file.
4. The READMEs, the defect log, #164's ship-log row, the templates.
5. CI (`ci-runner`, full run, since skills and evals changed).
6. After the merge: part 2 (ship-block writes the not-fixed findings to a tracked to-do), then step 3e.

---

## Open questions

1. **Defect app:** what brand name? Same style as the others (one word), e.g. *Triage*, *Ledger* or
   *Snag*. I'll write its plan with new-app-scaffold Phase 1.
2. **Images in git:** track the 12 landing images (about 19 MB) and the 10 persona portraits (about
   16 MB) in `design/`, or keep them untracked? Where are the persona prompts?
3. **`Gallery_App.md`:** delete it (it's Docket's text), or rewrite it from the Gallery illustration prompt?
4. **The old "ToDo Order" list** (`BergstomDomain_-_ToDo.md`, deleted): are its items in
   `BergstromDomain_ToDo.md`, or should I bring them back?
5. **Done or not:** `Dossier_Credentials.md` (course import), `Dossier_Assignment_Review.md`,
   `Dossier_Engagement_Changes.md`, `SkillsCategoriesReview.md`, `UserGuide_Story_Review.md`.
6. **`UAT_Results.md`:** track it, or keep it as your untracked working notes?
7. **`Reference_Data.ods`:** delete, or keep untracked as your working copy?
8. **Templates:** all of 1–10, or skip the optional 9 and 10?

---

## Answers (2026-12-16) and what was done

1. **Snag.** Draft plan `Snag_App.md` (6 open questions); new-app-scaffold Phase 1 completes it later.
2. **Images in git:** landing images for every app (built and future) and the persona portraits are
   tracked in `design/`. Persona prompts were written in Claude on the web and generated in ChatGPT:
   to paste into `design/personas/Persona_Portrait_Prompts.md`.
3. **Gallery:** rewritten as a basic draft from the landing image (largest personal app; 7 open questions).
4. **Old "ToDo Order" list:** checked: all three items are done (Blog Categories seeded, Occasions test
   data archived, Comments generalised in PR #76). Deleted.
5. **Dossier docs, SkillsCategoriesReview, UserGuide_Story_Review:** left in `active/`, untracked,
   until Nik reviews them.
6. **`UAT_Results.md`:** untracked for now.
7. **`Reference_Data.ods`:** untracked for now; later one file per app.
8. **Templates:** all ten (Plan and Blog Post included).

Not done in this PR, on purpose:
* `EagerLoading.md` stays until its Bullet warnings are triaged.
* Skill behaviour (a `Claude:` PR after this one, with evals): ship-block writes not-fixed review
  findings to a Defect/Change doc or ToDo line (part 2); feature-plan routes "change to something
  built" to `Change_-_TEMPLATE.md`; uat-feedback files defect docs in `active/` and adds defect-log
  rows instead of `docs/test-results/<app>/defects/`.
* Stale `docs/context-prompts/active/...` paths in older code comments that point at files moved
  long ago (e.g. `New_Feature_Toasts.md`); only paths moved in this PR were updated.

**Added before the PR was opened (Nik, 2026-12-16):** `context-prompts/future/` for apps and features
not started yet: `Docket_App.md`, `Gallery_App.md`, `Snag_App.md`, `Occasions_Feature_Family.md` and
`BergstromDomain_Feature_DORA_Metrics.md`. new-app-scaffold plans in `future/` and moves the doc to
`active/` at Block 0; feature-plan looks in both, and creates in `future/` when a plan is for later.
