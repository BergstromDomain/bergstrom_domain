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
bin/rails "snag:report[<summary>,<app>,<kind>]" DESCRIPTION_FILE=<scratchpad>/snag-<slug>.md PRIORITY=<priority>
```

The task prints `Snag #<N> reported: /snag/snags/<N>`. Keep the number: the PR body, round file or
report lists it.

- **In an eval** (the prompt says it is one), don't run it: write each exact command and its
  description file in the reply, so the eval leaves no snags on development.
- **Never on production,** and never with `RAILS_ENV=test` (the shared test database). On production
  Nik reports snags himself.
- **Summary:** the finding in plain words, under about 100 characters ("Blank token check skips on
  any SECRET_KEY_BASE_DUMMY value"). No commas: the rake argument list splits on them. Use a colon
  or a dash instead.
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
  (`bin/rails runner` through the model, on development) and adds the defect-log row.
- If `snag:report` refuses ("Not reported: …"), fix the argument it names and run it again. If
  development can't be reached, write the findings into the app's ToDos file as before, and say so.
  The next `snag:import_todos` brings them in.
