# Snag App

> **Draft, 2026-12-16.** A first plan for an app where people report defects on bergstromdomain.com,
> to look at later. new-app-scaffold Phase 1 turns it into the full plan (`App_-_TEMPLATE.md`); the
> open questions at the end come first. Until Snag exists, defects use
> `templates/Defect_-_TEMPLATE.md` and `docs/defect-log.md`.

# TASK
* Plan **Snag**, a defect tracker inside BergstromDomain: site users report what's wrong, and the
  site's admins triage and fix it.
* **Category:** Personal (Nik, 2026-12-17, Q-B13 of `archive/Change_-_Personal_andProfessional_apps.md`). In the Personal Apps menu, light theme.
* **Tag line:** Report what's wrong with the site and follow it to a fix. *(Proposal: draft, change freely.)*
* Outline the development blocks; confirm each before starting it. TDD as usual, coverage above 95%.

# APP DESCRIPTION
Anyone signed in can report a snag on any page of the site: what they did, what they expected, what
happened, with a screenshot. The report knows which app and page it came from. Admins triage it
(Bug / Polish / Change / Won't fix), link it to the PR that fixes it, and the reporter sees the status.

Later, the same list can hold the two other sources of defects that today live in documents:
* **Manual testing** by the site owner (now `docs/UAT_Results.md` and `docs/test-results/<app>/round-N.md`);
* **Review findings** from the subagents (now the PR body's "Review findings (not fixed)").

# PERMISSIONS MATRIX (first sketch)

| Action | Gary | Uno/Ulrika | Charlie/Chris/Curtis | Adam | Sam |
|---|---|---|---|---|---|
| Report a snag | ✗ (sign in) | ✓ | ✓ | ✓ | ✓ |
| See own reports and their status | ✗ | ✓ | ✓ | ✓ | ✓ |
| See everyone's reports | ✗ | ✗ | ✗ | ✓ | ✓ |
| Triage, change status, link a PR | ✗ | ✗ | ✗ | ✓ | ✓ |
| Delete (soft) | ✗ | ✗ | ✗ | ✓ | ✓ |

# DATA MODEL (first sketch)
* **Snag**: reporter, app (`app_name`), page URL, title, steps, expected, actual, screenshot,
  severity (Blocker / Major / Minor / Cosmetic), kind (Bug / Polish / Change), status
  (New / Triaged / Fixed / Won't fix / Duplicate), source (User / Manual testing / Review: subagent),
  fixed_in (PR), soft delete.
* **SnagComment**: or reuse the polymorphic `Comment` (Commentable).

# DEVELOPMENT BLOCKS (outline)
0. Scaffold (new-app-scaffold Block 0).
1. Report a snag: a "Report a snag" link in the footer or top bar that carries the current page and app.
2. My snags: the reporter's list and status.
3. Triage: the admins' list, filters by app, status and severity; status changes with a toast to the reporter.
4. Fix link: `fixed_in` PR, and "Fixed" shown to the reporter.
5. Import: today's defect log and UAT rounds, and ship-block's not-fixed review findings.
6. Metrics: open defects per app, time to fix, and the change failure rate for DORA Metrics.

# DEFERRED / PHASE 2
* Email notifications (waits for the PROD mail provider), public roadmap, voting, a GitHub issues sync.

# OPEN QUESTIONS
1. Technical name and commit prefix: `Defects`? (Needs a new `app_name` enum value, as every app does.)
2. Is it its own app in the Personal Apps menu, or a site-wide feature in the footer plus an admin page? (If it is an app, it is Personal: see Category above.)
3. May guests (Gary) report, with a captcha, or signed-in users only?
4. Does a reporter see other people's reports (to avoid duplicates), or only their own?
5. Do manual-testing and review findings move into Snag (step 5), or stay in documents?
6. Screenshots: uploaded by the reporter, or captured by the page?
