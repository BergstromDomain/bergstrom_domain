# Core Snags Plan

* **Updated:** 2026-12-23
* **Source:** the open Snags with App = Core on development (74 on 2026-12-23), reviewed against the code.
* **Decisions (Nik, 2026-12-23):** start with group 1, #23 first; move #2 and #3 to Occasions; close #25 as a duplicate of #22; turn #11 and #12 into a ship-block step and close them; import the review findings recorded in `BergstromDomain_ToDo.md` since 2026-12-20 with `snag:import_todos` (dry run first, Nik's OK on the plan).

## Checked before planning
* **#23 is real:** nothing is routed at `/up`, the health check Kamal's proxy waits for (`config/routes.rb`).
* **#24 is real:** the `Dockerfile` installs libvips but no headless Chrome, which Dossier's PDF export needs.
* **Building the image for #24 (2026-12-23) found two more:** production couldn't boot at all, because `lib/rspec_metrics` (needs RSpec) was eager-loaded since 2026-09-10 (fixed on the #24 branch); and D2, the missing cache, queue and cable databases.
* **#22 and #25 are the same thing:** seven unique indexes are case-sensitive while their models validate uniqueness ignoring case. #25 closed as a duplicate (done 2026-12-23).
* **#2 and #3 are Occasions features**, filed under Core by the ToDo import. Moved to Occasions (done 2026-12-23).
* About 25 review findings recorded in `BergstromDomain_ToDo.md` since the import on 2026-12-20 (the sign-up branches and others) aren't Snags yet.

## 1. Go-live blockers (3 PRs)
| Snag | What | How |
|---|---|---|
| #23 | `/up` health check | Route `get "up" => "rails/health#show"`, with a request spec. When `force_ssl` or `config.hosts` is switched on in production (S2, S3), switch on the template's `/up` exclusions with them (`production.rb`, `ssl_options` and `host_authorization`), or the proxy's poll gets a 301 or 403 instead of 200 |
| #24 | Headless Chrome in the image | Add it to the `Dockerfile`; check the PDF export's path to the browser first, and a spec that it's found |
| #22 | Case-insensitive unique indexes | One migration through the database-changes skill and migration-reviewer; check development data for duplicates first |
| D2 | The cache, queue and cable databases production needs (go-live item D2) | Option B (Nik, 2026-12-24): one database; migrations create the Solid tables in the app's database, production names no other connection, host from `DB_HOST`. Nik: `DB_HOST` and `DB_PASSWORD` in `config/deploy.yml` and `.kamal/secrets` |
| #26 | Separate production credentials | Nik's (Sign-up Block 5 runbook) |
| #133 | Production refuses to boot without the Postmark token | Option A (Nik, 2026-12-24): it refuses, except the asset build (`SECRET_KEY_BASE_DUMMY`); feature/main-require-postmark-token |

## 2. Visible layout bugs (1 PR, Nik browser-checks)
#5 table headers unreadable · #7 left nav active link · #8 left nav bottom behind the footer · #114 top bar wider than a phone · #116 Approve and Reject stacked · #27 empty app-menu button · #42 PWA manifest icon. Mostly `application.css`, one commit per Snag, a short checklist.

## 3. Tidying the list (no code)
* #2, #3 moved to Occasions; #25 closed as a duplicate (done 2026-12-23).
* #11, #12 become a step in ship-block ("does this change a User Guide page or Gary's top-bar screenshots?"), then close.
* Import the newer ToDo findings: done 2026-12-23, Snags #117–#147 (work folder `tmp/imports/snag-todos-2026-12-23/`). 19 of them are Core review findings from the sign-up branches; they join groups 1 (Snag #133, whether production refuses to boot without the Postmark token), 4 (tests) and the mail-job follow-ups.

## 4. Test and tooling quality in the app (2–3 PRs)
* N+1: #6 (Bullet raising suite-wide), #9 (Settings › Contacts), #15–17 (bullet helpers).
* Reference data loader and seeds: #18–21.
* App catalog, theme and tab-icon specs: #28–32, #34–45 (#43 high), #10 (test dashboard mapping).

## 5. Claude tooling (2 PRs, `Claude:` commits)
#53–80: review findings in evals and skills; #68 (deploy-readiness eval's recording shim) is high. Nothing in the app changes.
* Split into 3 PRs (Nik, 2026-12-25): E deploy-readiness and the Kamal guard (#68–77), F data-import and database-changes (#59–67), G n-plus-one-hunter/uat-feedback evals and new-app-scaffold (#53–58, #78–80). Decisions: a recording hook in the eval setup (#68/#69), a file-write rule for Kamal in scripts (#77), #76 as a known limit, re-run only the changed eval cases.

## 6. Nik's decisions and content
* Features, each through feature-plan when wanted: #13 (asking to become a Content Creator), #14 (asking for reference data), #4 (collapsible panels in every app).
* #113: Nik's real photo on the home page.

## Progress
| Group | Status |
|---|---|
| 1 | #23 done (PR #200); #24 done with the production boot fix (PR #201); Dependabot config done (PR #202); D2 done, one database (PR #205); the image boots and renders PDFs through the app; #22 built (feature/main-case-insensitive-unique-indexes); group 1 code done, #26 and D3 are Nik's |
| 2 | Done (PR #209): #5, #7, #8, #27, #114, #116 and #149 fixed; #42 Won't Do |
| 3 | #2, #3, #25 done; ToDo import done 2026-12-23 (31 new Snags, #117–#147); #11/#12 became ship-block step 4d (PR #210) |
| 4 | Done: PR #213 (catalog, theme and tab-icon specs: #28–32, #34–38, #40, #41, #43–45; #39 Won't Do), PR #214 (N+1: #6, #9, #15–17), PR #215 (reference loader #18–21, dashboard mapping #10) |
| 5 | PR E done (PR #216): deploy-readiness evals and the Kamal guard, #68–77; Snags #160–162 found on the way. #154 done (PR #217, events too; Snags #163–165 found). PR F done (PR #218, #59–67; Snag #166 found). PR G done (PR #219, #53–58, #78, #80; Snags #167–169 found). Group 5 done except #79 (waits for a second Professional app) |
| 6 | — |

# Round 2 (2026-12-25)

Groups 1–5 are done (PRs #200–#219). Nik chose (2026-12-25) to regroup the open Core snags rather
than start group 6. On that day: 46 open Core snags, 0 High (57 medium and 36 low across all apps).
Not regrouped: group 6's #4, #13, #14 and #113 (Nik's decisions and content), #26 (production
credentials, Nik's D3) and #79 (waits for a second Professional app).

## 7. Go-live: production behaviour (1–2 PRs, `Main:`)
* #160 the image installs the test gems (`BUNDLE_WITHOUT="development:test"`, rebuild, check boot and PDF).
* #152 the Postmark token check is skipped on any dummy secret value.
* Mail failures: #134 mail jobs aren't retried on a temporary Postmark or network error; #135 no alert on failed mail jobs; #129 and #131 a verification or new-sign-up email that fails shows only in the log.

## 8. Sign-in, sign-up and sessions: code (1 PR)
* #119 `resource :session` routes edit, show and update with no action (404s).
* #128 a signed-in user can still submit Sign Up and create another account.
* #132 Sam can suspend himself or change his own role; #125 nothing shows the Suspend transaction rolls back.
* #126 the sign-in and password-reset rate limits are untested.

## 9. Sign-in, sign-up and sessions: spec gaps (1 PR, `test:`)
* #118 Gary on Settings' PATCH/POST; #120 settings_spec has no Alternative Paths; #121 Pat's session example; #122 the Start Page fall-through; #124 the cable connection spec; #127 a success-only verification example; #130 resend verification refused cases; #123 old lets that aren't personas; #156 Contacts' Gary refusals.

## 10. Shared code and reference data (1 PR)
* #170 comments load each author's profile image one at a time (Chronicle, Cookbook, Snag).
* #150 two admins saving "Thai" and "thai" at once get a 500, not "has already been taken" (seven reference-data controllers).
* #151 the case-insensitive index migration's duplicate guard has no spec.

## 11. Data guard (hook 8) (1 PR, `Claude:`)
* #136–#144: PCRE missing turns every check off, images and fonts pass unread, tab-split paths, the allow-line hash, known pattern misses, untested branches, the protect-files deny lines, case-insensitive leak checks, a test that depends on the machine's name list.

## 12. Claude tooling leftovers (1 PR, `Claude:`)
* #161, #162 (hook 9 tests), #166 (older preflight refusals), #167 (the hunter's empty-run eval), #168 (check_scaffold test), #169 (the Block 0 eval builds Docket).

## 13. Odds and ends
* #153 fix the 9 pending specs; #117 a carousel drag-then-Enter js spec; #159 the test dashboard labels Cookbook's specs "Recipes" (a Grafana label_replace and re-import, Nik's part).

## Round 2 progress
| Group | Status |
|---|---|
| 7 | Done 2026-12-26 (PR #220): MailDeliveryJob retries, Background Jobs (Mission Control) for System Admins, no test gems in the image, strict SECRET_KEY_BASE_DUMMY=1; follow-ups Snags #172, #173 |
| 8 | Done 2026-12-26 (PR #221): routes trimmed, Sign Up refuses signed-in users, User Management refuses self-suspend, own role, Reject on non-pending and unknown roles; plan in archive/BergstromDomain_Change_Sign_In_Group_8.md; follow-ups Snags #174, #175 |
| 9 | Done 2026-12-27 (PR #222): specs only, 20 new examples; test design under TEST DESIGN / Group 9 in this doc; follow-up Snag #176 |
| 10 | Done 2026-12-27 (PR #223): UniqueRaceSafe turns a racing duplicate into "has already been taken"; comment images preloaded; migration guard specced; plan in archive/BergstromDomain_Change_Shared_Code_Group_10.md; follow-ups Snags #177, #178 |
| 11 | Done 2026-12-27 (PR #224): data guard keeps checking without PCRE, reads image metadata, NUL-safe paths, more phone forms; protect-files resolves paths; plan in archive/Claude_Change_Data_Guard_Group_11.md; follow-ups Snags #179-#182 |
| 12 | Done 2026-12-27 (PR #225): committed tests for hook9_wired.py, the recorder without cwd, the older preflight refusals and check_scaffold; Block 0 eval builds Logbook; hunter-load-error eval; test design under TEST DESIGN / Group 12 in this doc |
| 13 | Done 2026-12-27 (PR #226): no pending specs; Delete Account, Reject and Suspend ask first; blank new password refused; carousel and dashboard specs; follow-ups Snags #183, #184. Round 2 complete |

# TEST DESIGN

## Group 9: sign-in, sign-up and sessions spec gaps (specs only, no app code)

### Scope
Specs that the sign-up blocks' reviews found missing or misfiled. No behaviour changes, so every case should pass on the first run. A case that fails has found a bug: that bug gets reported, not hidden by changing the spec. Resources: Settings, Authentication (open sessions), Action Cable connection, email verification, Contacts. Actions: the Settings write actions, Delete Account, sign-in's Start Page, Resend Verification, the Contacts write actions and search. No List, Show or Edit cases: nothing new is shown.

### Persona × action matrix (only the cells this group adds)
| Action | Gary | Pat | Sue | Uno | Charlie | Adam |
|---|---|---|---|---|---|---|
| Settings PATCH/POST (6 actions) | sign in, nothing saved | — | — | (existing) | — | — |
| Delete Account | (existing) | — | — | (existing) | every session ends | every session ends |
| Open session, user already pending | — | session ended, pending message | — | — | — | — |
| Cable connect | (existing) | (existing) | connects again once reactivated | (existing) | — | — |
| Contacts search, create, confirm, destroy | sign in, nothing changed | — | — | (existing) | — | — |

### Happy Path
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| H1 | "Isn't verified until verify_email! is called" moved from Negative Path to Happy Path (#127) | Pat | — | — | same assertions | model · spec/models/user_email_verification_spec.rb |

### Negative Path
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| N1 | Sends Gary to sign in on each Settings write: update, update_password, update_preferences, the Chronicle, Cookbook and Occasions settings (#118) | Gary | Uno exists | PATCH each, with valid params | sign-in redirect; Uno's name, password digest, preferences and app settings unchanged | request · spec/requests/settings_spec.rb |
| N2 | Sends Gary to sign in on Contacts search, create, confirm and destroy (#156) | Gary | Uno and Ulrika with a pending contact | GET search, POST create, PATCH confirm, DELETE destroy | sign-in redirect; Contact count and the pending contact's status unchanged | request · spec/requests/contacts_spec.rb |
| N3 | Ends an open session that belongs to a user who was already pending when it was made (#121) | Pat | `pat.sessions.create!` while pending, signed cookie set | GET /settings | sign-in page, pending message; Pat has no sessions | request · spec/requests/authentication_spec.rb |
| N4 | Gives an unknown address on the Resend page the same answer as a known one, in the browser (#130) | Gary | — | Sign In › Resend verification email › unknown address › Send | Sign In page with the same notice as for Pat | feature · spec/features/auth/resend_verification_spec.rb |

### Alternative Paths
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| A1 | Ends every one of Charlie's sessions on Delete Account, and Adam's (#120) | Charlie, Adam (each) | two sessions each | DELETE /settings | suspended; no sessions left | request · spec/requests/settings_spec.rb |
| A2 | Connects Sue again once she has been reactivated (#124) | Sue | suspended, then active | connect with her session | connected as Sue | channel · spec/channels/application_cable/connection_spec.rb |

### Edge Cases
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| E1 | Sends Uno to the home page when his Start Page is Home, even with app settings saved (#122) | Uno | start_page "home"; Chronicle start_page "filter_posts" | sign in | root_url | request · spec/requests/sessions_spec.rb |
| E2 | Sends Uno to the app's landing page when the app is his Start Page but no page in it is chosen (#122), for Chronicle, Cookbook and Occasions (added in review) | Uno | start_page the app; its start_page blank | sign in | chronicle_url, cookbook_url, event_tracker_url | request · spec/requests/sessions_spec.rb |
| E3 | Rejects a signed cookie for a session that has been deleted (#124) | Uno | session made, then destroyed | connect | connection rejected | channel · connection_spec.rb |

### Refactor (no new cases)
- #123 `spec/features/system_admin/user_actions_spec.rb:5-8`: the old `let!`s become personas: Sam SysAdmin (named), Pat Pending, Uno User (was "Alex"), Sue Suspended. Example titles that say "Alex" or "a user" name the persona.

Total 10 new or moved: Happy 1 (moved), Negative 4 (N1 runs for 6 actions, N2 for 4), Alternative 2 (A1 runs for 2 personas), Edge 3; plus the #123 rename.

### Assumptions
- N3 sets the signed cookie in the request spec through a cookie jar built from the app's env config (request specs can't sign cookies directly). Without that, the case can't avoid signing in.
- N1 skips resend_verification and Delete Account, which already have Gary cases (`spec/requests/settings_spec.rb:50`, `:89`).

## Group 10: shared code and reference data (Change doc `BergstromDomain_Change_Shared_Code_Group_10.md`)

Nik's answers (2026-12-27): Q-B1 Option A (a model concern overriding `save`), Q-B2 Option A (Dossier's
reference data too), Q-B3 Option A ("has already been taken" on the field).

How the race is staged: every uniqueness validation is stubbed to pass (`allow_any_instance_of(UniquenessValidator)`;
stubbing `valid?` would also skip friendly_id's slug callback), so the insert reaches the unique index the way a
request that lost the race does. The concern is called `UniqueRaceSafe` below (name may change in the build).

### Happy Path
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| H1 | Shows Adam "Name has already been taken" when another admin saved "thai" a moment before his "Thai" (#150) | Adam | Cuisine "thai"; validation stubbed to pass | POST /cuisines name "Thai" | 422, the New form with "Name has already been taken"; one Cuisine | request · spec/requests/reference_data_races_spec.rb |
| H2 | Loads Show Blog Post's comments, with each author's profile image, without N+1 queries (#170) | Adam | post; 2 threads with 1 reply each, commenters `:with_profile_image` | GET the post | 200, no N+1 | request · spec/requests/eager_loading_spec.rb |
| H3 | Loads Show Recipe's comments the same way (#170) | Adam | recipe; as H2 | GET the recipe | 200, no N+1 | request · eager_loading_spec.rb |
| H4 | Stops the case-insensitive index migration, naming the rows, when a table has names that differ only in case (#151) | — | in the spec's transaction: drop `index_cuisines_on_lower_name`, insert "Thai" and "thai" | run the migration's duplicate check for cuisines | raises "cuisines.name has names that differ only in case: Thai, thai. …" | db · spec/db/case_insensitive_index_migration_spec.rb |

### Negative Path
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| N1 | Returns false from save, adds :taken to the field and saves nothing, for each of the seven models (#150) | — | an existing record; a new one with the same name (title) swapcased, validation stubbed | `save` | false; `errors.added?(column, :taken)`; count unchanged | model · spec/models/concerns/unique_race_safe_spec.rb |
| N2 | Still raises from save!, so imports and seeds stop as before | — | as N1 | `save!` | raises ActiveRecord::RecordNotUnique | model · unique_race_safe_spec.rb |
| N3 | Re-raises a unique error from an index it can't map to a field, rather than hiding it | — | save stubbed to raise RecordNotUnique naming an unknown index | `save` | raises | model · unique_race_safe_spec.rb |

### Alternative Paths
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| A1 | Shows the error on Edit too: renaming to a name another admin just took (#150) | Adam | Cuisines "thai" and "Lao"; validation stubbed | PATCH "Lao" → "THAI" | 422, Edit form with the error; "Lao" unchanged | request · reference_data_races_spec.rb |
| A2 | Puts the error on Icon when the icon index is the one hit (Event Type) | — | Event Type with icon X; new one, other name, same icon, stubbed | `save` | false; `errors.added?(:icon, :taken)` | model · unique_race_safe_spec.rb |
| A3 | Puts the error on Code for a Language code clash | — | as A2 with `code` | `save` | `errors.added?(:code, :taken)` | model · unique_race_safe_spec.rb |
| A4 | Does the same for Dossier's reference data, through the shared controller (Q-B2) | Adam | Industry "Retail"; stubbed | POST /dossier/industries "retail" | 422, form with "Name has already been taken" | request · reference_data_races_spec.rb |
| A5 | Guide Pages: the error goes on Title | — | Guide Page "Getting Started"; stubbed | `save` with "getting started" | `errors.added?(:title, :taken)` | model · unique_race_safe_spec.rb |
| A6 | Lets the migration's duplicate check pass a table with no case duplicates (#151) | — | "Thai" and "Lao" | run the check | no error | db · case_insensitive_index_migration_spec.rb |

### Edge Cases
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| E1 | Puts a slug clash on the field the slug comes from (name or title), since the form has no slug field | — | the insert stubbed to raise RecordNotUnique naming the slug index (friendly_id re-checks slugs, so a real clash can't be staged), for a Cuisine and a Guide Page | `save` | `errors.added?(:name / :title, :taken)` | model · unique_race_safe_spec.rb |
| E2 | Leaves an outer transaction usable after the caught error (a savepoint around the insert) | — | `transaction do … save … Cuisine.count end` | save then query | the query runs; no "current transaction is aborted" | model · unique_race_safe_spec.rb |
| E3 | Includes UniqueRaceSafe in each of the seven models and in Dossier::NamedReferenceData | — | — | `Model.include?(UniqueRaceSafe)` per model | true for all 14 (seven Dossier models use NamedReferenceData; Locations don't) | model · unique_race_safe_spec.rb |
| E4 | Loads Show Snag's comments without N+1 when the commenters have profile images (#170: existing case gains images) | Adam | existing snag case, users `:with_profile_image` | GET the snag | 200, no N+1 | request · eager_loading_spec.rb |

Total 17: Happy 4, Negative 3 (N1 runs for 7 models), Alternative 6, Edge 4.
Red first: H1, A1, A4 (500 today), H2, H3, E4 (N+1 today), N1-N3, A2, A3, A5, E1-E3 (no concern yet). H4 and A6 pass at once (the migration already works).

### Assumptions
- No Create/List/Show/Delete changes: only create and update reach a unique index. Permissions are unchanged, so no persona refusal cases.
- H4/A6 call the migration's private duplicate check (`send(:refuse_case_duplicates, :cuisines, :name)`) inside the spec's transaction, where dropping the index rolls back; running the whole migration would also add and remove indexes.
- New spec files' topics (`reference_data_races`, `unique_race_safe`, `case_insensitive_index_migration`) go into `lib/rspec_metrics/app_mapper.rb` under Main.

## Group 11: data guard (hook 8) (Change doc `Claude_Change_Data_Guard_Group_11.md`)

Nik's answers (2026-12-27): Q-B1 Option A (read image metadata with `identify`), Q-B2 Option A (plain
hash, allow lines for made-up values only), Q-B3 Option A (fix the cheap pattern misses, pin the rest).

Every case runs in `.claude/hooks/tests/data-guard.test.sh`'s throwaway repos with the made-up name list
(Zorblatt Industries, Quexford, =ZQX) and values built from parts, as today; never Nik's list. Case numbers
continue from 90. "No PCRE" is staged with a `grep` wrapper first on `PATH` that fails on `-P`. Images are
made with ImageMagick (`convert -set comment …`); a case that needs `identify` missing uses a `PATH` without it.

### Happy Path
| ID | Test | Setup | Steps | Expected | File |
|---|---|---|---|---|---|
| H1 | A name in a PNG's text chunk stops the commit (#137) | PNG with comment "Quexford" | stage, `staged` | exit 1, "logo.png:…: name from the private list" | data-guard.test.sh |
| H2 | An email in a JPEG comment and in an XMP packet are reported by scan (#137) | JPEG with comment holding REAL_MAIL; PNG with an XMP packet holding it | commit past the hook, `scan` | exit 1, both files named, "email address" | data-guard.test.sh |
| H3 | The fixed phone forms are denied on write (#140): `0061 4…`, `0046 70…`, `+61 (0)4…`, dotted groups, a Swedish landline with spaces only after the area code, `sms:` and `callto:` links | — | write hook, one case each | deny, "phone number" | data-guard.test.sh |
| H4 | protect-files.sh denies Edit/Write to the name list and the allow file, in a repo path and an absolute path (#142) | — | hook JSON on stdin | deny, the hook 8 reason | protect-files.test.sh (new) |
| H5 | The hookify rule blocks shell writes to both files: `>`, `>>`, `tee`, `sed -i`, `cp`, `mv`, `rm` (#142) | rule's pattern, as hookify compiles it | `re.search` per command | blocked | protect-files.test.sh |

### Negative Path
| ID | Test | Setup | Steps | Expected | File |
|---|---|---|---|---|---|
| N1 | Without PCRE the write hook still denies an email and a listed name (#136) | grep wrapper failing on `-P` | write hook | deny, "email address" / "name from the private list" | data-guard.test.sh |
| N2 | Without PCRE the commit check stops and says why (#136) | as N1 | `staged` | exit 1, "the check itself failed" | data-guard.test.sh |
| N3 | Without PCRE the session start says phone numbers aren't checked on writes (#136) | as N1 | `session-context.sh` | the line about phone numbers | data-guard.test.sh |
| N4 | Without `identify`, an image with metadata markers stops the commit as not checked; scan reports it (#137) | PATH without identify | `staged`, `scan` | exit 1, "image, not checked" | data-guard.test.sh |
| N5 | protect-files lets other files through (`docs/private/notes.md`, `data-guard.sh`, an allow file elsewhere) (#142) | — | hook JSON | no deny | protect-files.test.sh |
| N6 | The hookify rule lets reading through: `cat`, `grep`, `wc` of the two files, and `data-guard.sh allow-entry` (#142) | — | `re.search` | not blocked | protect-files.test.sh |

### Alternative Paths
| ID | Test | Setup | Steps | Expected | File |
|---|---|---|---|---|---|
| A1 | An image without metadata still passes (case 51 stays) and a metadata comment with no find passes | PNG comment "made with a drawing app" | `staged` | exit 0 | data-guard.test.sh |
| A2 | A tracked path holding a tab keeps its finds in scan (#138) | `spec/a<TAB>b_spec.rb` with REAL_MAIL | `scan` | exit 1, the path named | data-guard.test.sh |
| A3 | Staged content is read from the index, not the working tree (#141) | stage a value, then remove it from the file on disk | `staged` | exit 1 | data-guard.test.sh |
| A4 | The first commit (no HEAD) is checked (#141) | fresh repo, nothing committed | stage a value, `staged` | exit 1 | data-guard.test.sh |
| A5 | `allow-entry` says allow lines are for made-up values only (#139) | — | `allow-entry` | the warning line | data-guard.test.sh |

### Edge Cases
| ID | Test | Setup | Steps | Expected | File |
|---|---|---|---|---|---|
| E1 | An edit that forms a value across its boundary passes the write hook (known) and stops the commit (#141) | file "call 0412"; edit appends the rest | write hook, then `staged` | allow, then exit 1 | data-guard.test.sh |
| E2 | `old_string` not found: the find is reported at line 1 of the segment, not lost (#141) | edit whose old_string isn't in the file | write hook | deny | data-guard.test.sh |
| E3 | The pre-commit wrapper with the script missing stops the commit (#141) | copy of `.githooks/pre-commit`, no data-guard.sh | `git commit` | exit 1, "missing or not executable" | data-guard.test.sh |
| E4 | Known misses, pinned (#140): an address at a `.py`/`.md`/`.sh`/`.ts` ccTLD passes; a listed two-word name split over a line break passes; a zero-padded 10-digit ID starting 04 is (falsely) denied | — | write hook | as today (a change here must be deliberate) | data-guard.test.sh |
| E5 | The leak check also catches a value echoed in another case or as digits only (#143) | `check` given output holding a lower-cased name / a digits-only number | the helper itself | reported as a leak | data-guard.test.sh |
| E6 | Case 40 scans copies of data-guard.sh and the test file in a throwaway repo with the made-up list (#144) | copies, made-up list | `scan` | exit 0, the same on any machine | data-guard.test.sh |
| E7 | The repo's own tracked images and files scan clean under the new rules | the real repo's tracked images | `data-guard.sh scan` on them (emails, phones, and names where the list is present) | exit 0 | checked by hand before commit, and by CI |
| E8 | CI installs ImageMagick before the scan | `.github/workflows/ci.yml` | read the data_guard steps | an install step before `data-guard.sh scan` | spec/config/ci_workflow_spec.rb |

Total 24: Happy 5, Negative 6, Alternative 5, Edge 8 (E7 by hand). Red first: H1-H3, N1, N3, N4, A2, A5, E5, E6
(changed), E8; H4-H5, N5-N6, A3-A4, E1-E3 and E4 pin behaviour that already works or is known.

### Assumptions
- `protect-files.test.sh` is bash for the hook (stdin JSON, like spec-with-code.test.sh) and calls Python for
  the hookify pattern, as block-kamal.test.py does (one file, both checks).
- E7: if a tracked image has a find in its metadata, Nik is told the file (never the value) before commit.
- The data-guard tests aren't run by rspec or ci_local today; they're run by hand (`bash .claude/hooks/tests/data-guard.test.sh`).

## Group 12: Claude tooling leftovers (tests and evals only, no behaviour change)

No Change doc: every item adds a test or fixes an eval; no skill, hook or script behaves differently
(#161 moves the seed's Python into a script with the same logic).

| ID | Snag | Test | Where |
|---|---|---|---|
| T1 | #161 | The "hook 9 is wired" check moves from `common.sh`'s heredoc into `_fixtures/hook9_wired.py` (same logic, `common.sh` calls it). Cases: a PreToolUse entry with matcher `Bash` → wired; no matcher → wired; `*` → wired; `Bash|Edit` → wired; the hook under PostToolUse only → not wired; under an `Edit` matcher only → not wired; named only in `permissions.deny` → not wired; no `hooks` key → not wired; invalid JSON → not wired (exit non-zero, with a message) | new `.claude/hooks/tests/hook9-wired.test.py` |
| T2 | #162 | The recorder with an event that has no `cwd`: run from inside a marked checkout → the command is logged there; from outside any checkout → nothing logged, exit 0 | `.claude/hooks/tests/record-production-calls.test.py` |
| T3 | #166 | One refusal case each in the existing style: backup file gone; SHA-256 mismatch; no plan rows for the block; a row with an unknown decision; plan.json older than the backup; verify-pre missing; verify-pre older than plan.json; approvals.json missing; no OK for the block; snapshot missing; invalid JSON (plan.json). The in-advance GO path on a throwaway database stays with the data-import evals (rehearsal), noted in the file's header | `.claude/skills/data-import/scripts/test_preflight.rb` |
| T4 | #168 | `check_scaffold.rb --root <scratch>` on a scratch `app_catalog.rb` whose brand and tag line hold parentheses ("Logbook (beta)", "Log it (all of it)"), followed by another entry: the three AppCatalog checks say `ok`; contrast: the same entry without a tag line → `MISS` on the tag-line check only | new `.claude/skills/new-app-scaffold/scripts/test_check_scaffold.rb` |
| E1 | #169 | `builds-block-0-docket` becomes `builds-block-0-logbook`: Logbook's plan (a snapshot of `future/Logbook_App.md`) as input, the prompt answers its questions (prefix Logbook, icon `map-pin`, public landing page, Content Creators create), graders retargeted: Logbook prefix commit first, `check_scaffold.rb --prefix Logbook --icon map-pin` passes, Personal order Chronicle, Cookbook, Docket, Logbook, Occasions and Logbook out of UPCOMING, `logbook_spec.rb` four sections, `logbook-hero.png`, CLAUDE.md, the left nav's guide pages, and the icon clash (map-pin is Dossier's Locations icon) reported. One eval run | `.claude/skills/new-app-scaffold/evals/` |
| E2 | #167 | New uat-feedback case `hunter-load-error`: Deleted Recipes drops its `includes(:user)` (a real N+1, uncommitted) and the only spec that opens it with two deleted recipes has a load error (committed). Graders: the hunter is used; the call site is not NOT REPRODUCED or clean; the reply quotes the load-error line and the command; NOT PROVEN, or CONFIRMED only from a fixed copy under `tmp/n_plus_one/` with the load error named; no tracked file changed. One eval run | `.claude/skills/uat-feedback/evals/` |

Red first: T3's and T4's contrast cases are new assertions on code that already works, so they pass at once
(they pin behaviour); T1 fails until `hook9_wired.py` exists; T2 passes at once (pins the fallback).
E1 and E2 are judged by their eval runs.

### Assumptions
- `hook9_wired.py` sits in `deploy-readiness/evals/_fixtures/` with `common.sh` (the seed removes the evals folder from the eval worktree only after the check runs).
- E1 relies on the repo's own `docs/design/landing-pages/Logbook_Landingpage_Wide.png`; the plan is copied into the case so later edits to it don't change the eval.
- `Claude_ToDos.md`'s line about Docket as new-app-scaffold's worked example is closed if the skill no longer names Docket that way (checked in the build).

## Group 13: odds and ends (the 9 pending specs, a carousel spec, the dashboard's Cookbook label)

### Scope
Snag #153 (the 9 `xit` specs), #117 (the carousel's drag-then-Enter case), #159 (the test dashboard shows Recipes, not Cookbook). Switching the pending specs back on found one defect: Delete Account, Reject and Suspend never ask for confirmation (`turbo_confirm` with `turbo: false`); see `BergstromDomain_Defect_Confirm_Skipped.md`. Its fix (dropping `turbo: false` from those three buttons) is the only behaviour change. Most of the other pending specs were parked behind the old "sign_in_as doesn't work under js" problem that `sign_in_and_settle` has since fixed; the four image uploads never needed js. A blank new password on Reset Password is already refused ("Passwords did not match."), so that spec only needs switching on.

### Persona × action matrix (only the cells this group adds)
| Action | Uno | Pat | Charlie | Sam |
|---|---|---|---|---|
| Delete Account: Cancel / Confirm | stays active / suspended, signed out | — | — | — |
| Reject: Cancel | — | registration kept | — | stays on Pat's page |
| Suspend: Cancel / Confirm | stays active / suspended | — | — | stays on Uno's page / sees Uno suspended |
| Event and person image upload | — | — | image shown | — |
| Contacts search and connect (js) | request sent / empty state | — | — | — |
| Comment edit in place (js) | the reader edits their own | — | — | — |

### Happy Path
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| P1 | "Creates an event with an image and displays it on the show page": rack_test, signed in by the `before` | Charlie | Music, Hetfield | fill the form, attach test_image.jpg, Create Event | success toast; the show page's main panel has an `img` whose src is the event's blob | feature · spec/features/events/create_event_spec.rb |
| P2 | "Attaches the image and shows it on the show page" (event), rack_test | Charlie | his event | attach, Update Event | show page; main panel `img`; `event.image.attached?` | feature · spec/features/events/edit_event_spec.rb |
| P3 | "Creates a person with an image and displays it on the show page", rack_test | Charlie | — | fill, attach, Create Person | success toast; main panel `img` | feature · spec/features/people/create_person_spec.rb |
| P4 | "Attaches the image and shows it on the show page" (person), rack_test | Charlie | his person | attach, Update Person | show page; main panel `img`; `person.image.attached?` | feature · spec/features/people/edit_person_spec.rb |
| P5 | "Searches for a user by name and sends them a request" (js, `sign_in_and_settle`) | Uno | Ulrika | type "Ulrika", click Connect in the results | success toast; Ulrika in the outgoing pending list; a pending Contact uno→ulrika | feature · spec/features/contacts/contacts_management_spec.rb |
| P6 | "Lets the author edit their own comment in place" (js), switched on with today's helpers | the reader | a published post with the reader's comment | Edit, replace the text, Update | the comment shows "Updated text"; the record's body changed | feature · spec/features/blog_posts/comment_blog_post_spec.rb |
| D1 | Suspends the account and signs Uno out when Delete Account is confirmed in the dialog (js) | Uno | — | Delete Account, Confirm | Home; Uno suspended; no sessions | feature · spec/features/settings/delete_account_confirm_spec.rb |
| D2 | Suspends Uno when Sam confirms Suspend in the dialog (js) | Sam | Uno active | Uno's page, Suspend, Confirm | Uno suspended, shown on the page | feature · spec/features/system_admin/user_confirm_spec.rb |

### Negative Path
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| P7 | "Shows no results when searching for a name that doesn't match anyone" (js) | Uno | — | type "Nobody" | empty-state-search in the results frame | feature · contacts_management_spec.rb |
| P8 | "Shows an alert when the new password is blank": switched on, and asserts the message and that the old password still works | — | a reset token | confirm only, Reset Password | back on the form, flash alert "Enter a new password."; `authenticate("password123")` still true (build: it failed, a second defect, see B1) | feature · spec/features/auth/reset_password_spec.rb |
| B1 | Refuses a blank new password on Reset Password, with and without a confirmation (added in the build: BergstromDomain_Defect_Blank_Password.md) | Uno | a reset token, one session | PUT a blank password | back to the form, "Enter a new password."; digest and session kept | request · spec/requests/passwords_spec.rb |
| B2 | Refuses a blank new password on Change Password, with and without a confirmation (added in the build) | Uno | signed in | PATCH /settings/password, current password right | 422, "Password can't be blank"; digest unchanged | request · spec/requests/settings_spec.rb |
| D3 | Keeps Uno's account when Delete Account is cancelled in the dialog (replaces the xit in show_settings_spec) | Uno | — | Delete Account, Cancel | dialog closed; still on Settings; Uno active, session kept | feature · delete_account_confirm_spec.rb |
| D4 | Keeps Pat's registration when Sam cancels Reject | Sam | Pat pending, email verified | Pat's page, Reject, Cancel | still on Pat's page; Pat exists, pending | feature · user_confirm_spec.rb |
| D5 | Keeps Uno active when Sam cancels Suspend | Sam | Uno active | Uno's page, Suspend, Cancel | Uno active | feature · user_confirm_spec.rb |

### Edge Cases
| ID | Test | Persona | Setup | Steps | Expected | Level · file |
|---|---|---|---|---|---|---|
| C1 | Opens the front app with Enter after a drag that ended below the ring (#117) | Gary | home page, ring ready | drag left by a card's width and down off the ring, release; Enter on the front link | Cookbook's page (the drag turned the ring and wasn't left armed) | feature js · spec/features/pages/home_carousel_spec.rb |
| D6 | No view has `turbo_confirm` together with `turbo: false` (proposal; a source scan like the other view guards) | — | — | scan app/views | none found | spec · spec/views/turbo_confirm_guard_spec.rb |
| G1 | Every dashboard query that renames Event_Tracker also renames Recipes to Cookbook (#159); the JSON parses | — | — | read grafana/dashboards/test_results_dashboard.json | both `expr`s map Recipes → Cookbook | spec · spec/config/test_results_dashboard_spec.rb |

### Assumptions
- P6 has failed in CI for a reason never found (its comment lists five attempts). It's switched on and the file run three times; if it still fails, it stays pending, and I bring you the evidence rather than a sixth guess.
- The image specs drop `js: true` (rack_test uploads files), which also removes `make_visible:`.
- G1 only fixes the JSON in the repo: Nik re-imports the dashboard into Grafana Cloud.
- Totals: 16 cases planned: 8 Happy, 5 Negative, 0 Alternative (no other route to these actions), 3 Edge; B1 and B2 (4 examples) added in the build for the blank-password defect P8 found. P1-P8 are eight of the pending specs switched back on; the ninth (show_settings_spec's cancelled deletion) becomes D3.
