# Reporting an open finding to Snag

Every finding that a skill leaves open goes into Snag, the site's defect tracker, as one snag:
- review findings not fixed before a push;
- UAT items deferred or waiting on Nik;
- a second deploy still to do;
- dead code;
- a go-live problem outside the checklist.

This replaces writing review findings into the `*_ToDos.md` files (Nik, 2026-12-24). Those files stay
for Nik's own notes, and for to-dos that aren't findings.

## The command

Write the description to a file in the scratchpad, then report it on **development**:

```bash
bin/rails 'snag:report[<summary>,<app>,<kind>]' DESCRIPTION_FILE=<scratchpad>/snag-<slug>.md PRIORITY=<priority>
```

**One command per finding, each on its own** (no `;`, `&&` chains or loops), and check each one:
it must exit 0 and print `Snag #<N> reported: /snag/snags/<N>`. Write the number down against the
finding. Anything else (`Not reported: …`, a pending migration, a connection error) means that
finding is **not** in Snag yet: fix it and run it again, or use the fallback below. Before you write
"Reported to Snag", check that every finding has a number.

- **In an eval** (the prompt says it is one), don't run it: write each exact command and its
  description file in the reply, so the eval leaves no snags on development.
- **Never on production,** and never with `RAILS_ENV=test` (the shared test database). On production
  Nik reports snags himself.
- **Summary:** the finding in plain words, under about 100 characters ("Token check skipped on any
  dummy secret value"). Keep it in single quotes as above, and keep code out of it: no commas (the
  rake argument list splits on them; use a colon or a dash), no `'`, and no backticks, `$` or `"`.
  Code, file names and quotes go in the description file, which the shell never reads. A refusal
  that blames App or Kind when they look right usually means a comma in the summary.
- **App:** the app the finding is in, by its key:
  - `event_tracker`, `blog_posts`, `recipes`, `dossier`, `docket` or `snag`;
  - `core` for `Main`, `Claude` and site-wide findings.
- **Kind:**
  - `bug` for a defect, a test gap or a silent failure;
  - `new_feature` for a deferred Change;
  - `other` for a follow-up task (a second deploy, something Nik supplies).
- **Priority:** from the reviewer's rating:

  | Rating | PRIORITY |
  |---|---|
  | silent failure CRITICAL; test gap 8–10; Blocker | `critical` |
  | silent failure HIGH; Major; needed before go-live or a PROD run | `high` |
  | silent failure MEDIUM; test gap 5–7; test-code finding not blocking (items 4–6, 8); permission LISTED | `medium` |
  | test gap 1–4; nit; Minor or Cosmetic | `low` |

- **Description file** (Markdown; each paragraph is kept):

  ```
  <rating or severity> `<file>:<line>` (as of <short SHA>): <the finding>.

  Fix: <the suggested fix>.

  Found by <reviewer or source> on <branch> (<YYYY-MM-DD>).
  ```

  No personal data: the data guard checks the repo, not the snag, so you have to keep it out yourself.

One snag per finding. If two reviewers found the same thing, it's one snag with both names. Leave out
findings you judged wrong: they stay in the PR body with the reason. They don't become snags.

## Afterwards

- The PR body (or the report) lists each finding with its number: `- Snag #<N> [<rating>] <file>:<line>: <one line>`,
  and ends with `Reported to Snag on development.`
- When a later PR fixes the snag, ship-block Phase 2 sets it to **Done** with **Fixed In** `PR #<N>`
  on development, with `update!` so a refusal raises instead of returning false, and checks it
  printed Done before adding the defect-log row:
  `bin/rails runner 'Snag.find(<N>).update!(status: :done, fixed_in: "PR #<M>"); p Snag.find(<N>).slice(:id, :status, :fixed_in)'`
- Development is now the only record of these findings (they're no longer in git). The data-import
  backups (`.claude/skills/data-import/scripts/backup.rb`) cover it; before resetting or replacing
  the development database, Nik takes one.

## Fallback: development can't be reached

If `snag:report` can't run at all (the database is down, a migration is pending and can't be run
now), write those findings into a tracked ToDos file on the branch, in the format
`snag:import_todos` reads, so the next import brings them in:

- **File:** the app's ToDos file under `docs/context-prompts/active/` (`<Brand>_ToDos.md`;
  `BergstromDomain_ToDo.md` for `Main`, `Claude_ToDos.md` for `.claude/`).
- **Section:** `## Review findings not fixed: <branch> (<YYYY-MM-DD>)`, then one line per finding:
  `- [ ] <TAG> <file>:<line> (as of <short SHA>): <the finding>. Fix: <suggested fix>. (<reviewer>)`,
  where `<TAG>` is the word the importer reads for the priority: `CRITICAL`, `HIGH`, `MEDIUM` or `LOW`,
  from the table above (a Blocker is `CRITICAL`, a [6] gap `MEDIUM`, and so on; keep the original
  rating after it, e.g. `MEDIUM [6]`). The importer makes every line in this section a `bug`: after
  the import, set the kind by hand for a deferred Change (`new_feature`) or a follow-up (`other`).
- **Commit** it on its own: `<App>: docs: review findings not fixed on <branch> recorded in <file>`.
- The PR body's list then ends with `Recorded in <file> (development was unreachable).` instead of
  "Reported to Snag", and the reply says so.
- **Some reported, some not:** each finding's line in the PR body says where it went (`Snag #<N> …`
  or `<file> …`), and the closing line names both: `Reported to Snag on development; <n> recorded in <file>.`
