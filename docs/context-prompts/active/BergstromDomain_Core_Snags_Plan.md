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
