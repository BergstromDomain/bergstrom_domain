# Defect log

One row per defect once it's fixed (or closed). Started 2026-12-16, when defect documents stopped
being kept after the fix (`context-prompts/README.md`). The Snag app replaces this later.

* **Source:** `Manual` (found in manual testing), `Review: <subagent>` (a reviewer's not-fixed finding,
  fixed later), `CI` (found by a failing GitHub check), `User` (reported by a site user).
* **Severity:** Blocker / Major / Minor / Cosmetic.

| Date fixed | App | Defect | Source | Severity | Found in | Fixed in | Lesson (if any) |
|---|---|---|---|---|---|---|---|
| 2026-12-17 | Claude | rails-conventions `check_refs.sh` printed `OK: 0 paths, 0 names` and exited 0 when it checked nothing (outside the repo, skill docs missing) | Review: silent-failure-hunter | Major | #169 | feature/claude-check-refs-fail-loudly | A checker must fail when it found nothing to check; test the failure path, not only the green one |
| 2026-12-17 | Claude | `check_refs.sh` skipped bare UPPER_SNAKE constants, namespaces, class methods and setters without counting them | Review: silent-failure-hunter | Minor | #169 | feature/claude-check-refs-fail-loudly | |
| 2026-12-17 | Claude | `check_refs.sh` method check matched substrings in any class (`can_read` passed via `can_read?`, `Policy#full_name` via `Person#full_name`) | Review: silent-failure-hunter | Minor | #169 | feature/claude-check-refs-fail-loudly | |
| 2026-12-17 | Claude | `check_refs.sh` hid grep errors with `2>/dev/null` | Review: silent-failure-hunter | Minor | #169 | feature/claude-check-refs-fail-loudly | |
| 2026-12-17 | Claude | No test of `check_refs.sh`'s failure path | Review: pr-test-analyzer | Minor | #169 | feature/claude-check-refs-fail-loudly | `scripts/test_check_refs.sh`, 8 cases |
| 2026-12-17 | Main | `db/seeds.rb` had no production guard: `db:prepare` (run by `bin/docker-entrypoint` on every start) seeds a new database, so production would get the named test personas, incl. Sam SysAdmin, with the password in this public repo | Review: step 3h plan | Blocker | step 3h plan (read, then checked against Rails 8.1.4.1 `DatabaseTasks#prepare_all`) | feature/production-seeds-safety | `db:prepare` seeds a new database by itself; treat `db/seeds.rb` as production code |
| 2026-12-17 | Main | The real admin seed set no first or last name (both required) and left `status` at its `pending` default, so seeding a new database failed, and the admin would be locked out once sign-in checks status | Review: step 3h PR A | Major | found while specing P1 | feature/production-seeds-safety | |
| 2026-12-17 | Main | `reference:load` said "nothing saved" and left the block out of `log.json` when an error came after the commit (logo uploads run in `after_commit`) (F1) | Review: silent-failure-hunter | Major | #164 | feature/production-seeds-safety | The database decides which message is true, not where the exception was caught |
| 2026-12-17 | Main | `reference:load` parsed `manifest.json`, `approvals.json`, `backup.json` and `log.json` only after the commit, so a malformed one stopped `log.json` from being written (F2) | Review: silent-failure-hunter | Major | #164 | feature/production-seeds-safety | Check every input before the first write |
| 2026-12-17 | Main | After a failed dry run, `reference:load` said blocks were "saved" (F4) | Review: silent-failure-hunter | Minor | #164 | feature/production-seeds-safety | |
| 2026-12-17 | Main | `reference:load` used an approval that named no database for any database (F5, app half; preflight half in step 3h PR B) | Review: silent-failure-hunter | Minor | #164 | feature/production-seeds-safety | |
| 2026-12-17 | Claude | data-import `preflight.rb` took the first approval for a block, `reference:load` the latest (F5, preflight half) | Review: silent-failure-hunter | Minor | #163 | feature/claude-database-changes | One rule in both places: the database must match, the latest OK counts |
| 2026-12-17 | Claude | `preflight.rb` passed a verifier report with any line reading "BLOCKING: none", not only its header (F6) | Review: silent-failure-hunter | Major | #163 | feature/claude-database-changes | `scripts/test_preflight.rb`, 6 cases |
| 2026-12-17 | Claude | `preflight.rb` didn't compare plan.json's database with the target (F7) | Review: silent-failure-hunter | Major | #163 | feature/claude-database-changes | |
| 2026-12-17 | Claude | `preflight.rb` reported an unreadable backup `made_at` as "older than 12 hours" (F8) | Review: silent-failure-hunter | Minor | #163 | feature/claude-database-changes | |
| 2026-12-19 | Main | Rejecting a pending user never sent the rejection email: the mail job was queued with the User, then the User was deleted, so the job couldn't load it | Review: pr-test-analyzer (the spec its finding asked for exposed it) | Major | Sign-up approval (since the start) | feature/snag-report | A queued email must not depend on a record the same request deletes; test the deferred job, not only that it was queued |
| 2026-12-19 | Snag | Back on a snag's page took an admin to their own My Snags, where someone else's snag isn't listed | Review: pr-test-analyzer | Minor | #182 | feature/snag-all-snags | Back goes where the persona came from; check it for every persona who can open the page |
| 2026-12-23 | Main | No refused-case specs for app users, content creators or Adam Admin on most User Management actions (only Gary was covered, some not even him) | Review: persona-permission-auditor | Major | #194 | #198 | A refusal table (every persona × every action, each checking nothing changed) closes a whole class of gaps at once |
| 2026-12-23 | Main | Production had no mail delivery method and its email links pointed at example.com, so no sign-up email could arrive | Review: silent-failure-hunter | Blocker | #196 | #199 | |
| 2026-12-22 | Main | Changing the email address in Settings cleared the verified flag but sent no verification email | Review: silent-failure-hunter | Major | #196 | #197 | |
| 2026-12-23 | Main | The not-verified envelope in Settings used `--color-error`, which neither theme defines, so it had no colour | Review: test-code-reviewer | Cosmetic | #176 | #198 | A theme spec now fails on any stylesheet variable nothing defines |
| 2026-12-24 | Main | Table headers were faint grey in every app: a second `.data-table` block in application.css overrode the first (Snag #5) | Manual | Minor | — | #209 | A spec now fails if a selector gets a second block |
| 2026-12-24 | Main | No left nav link showed the page you were on: `left_nav_link_class` existed but no link used it (Snag #7) | Manual | Minor | — | #209 | Rails' `current_page?` ignores the query string when the link has none, so preset-filter links need their own match |
| 2026-12-24 | Main | The left nav's last links sat behind the footer and couldn't be reached: the nav was 100vh tall below a 56px top bar (Snag #8) | Manual | Major | Guide image capture | #209 | |
| 2026-12-24 | Main | An app category with no apps would show a top bar menu button that opens an empty list (Snag #27) | Review: silent-failure-hunter | Minor | feature/main-personal-professional-apps | #209 | |
| 2026-12-24 | Main | The top bar was 465px wide on a 390px phone, so every page scrolled sideways and Sign In was cut off (Snag #114) | Manual | Major | Home page Block 3 (#189) | #209 | |
| 2026-12-24 | Main | Approve and Reject were stacked on a pending user's page: `.action-group` had no style (Snag #116) | Manual | Cosmetic | Sign-up Block 5 (#199) | #209 | |
