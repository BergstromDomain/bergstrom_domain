---
name: test-case-design
description: Designs the test cases for a feature in this Rails app in two phases. Before any code, turn the planned functionality into a complete test list (Happy / Negative / Alternative / Edge; Create, List, Show, Edit, Delete; every persona from Gary Guest to Sam SysAdmin). After the code is green, have the test-code-reviewer subagent check the spec code and fix its blocking findings, then review the final design white-box and add tests until coverage is over 95%, aiming for 100%. Use this whenever a new app, feature, block, defect fix or planning doc in docs/context-prompts/ is about to be built, when the user says "design the tests", "test plan", "test cases", "what should we test", "TDD", "start block N", or asks for coverage, white-box tests, missing tests, a review of the test code or "get coverage up", even if they don't name this skill.
---

# Test Case Design

This app is built Red → Green → Refactor, and its specs are organised in four sections, named exactly `Happy Path`, `Negative Path`, `Alternative Paths` and `Edge Cases` in the specs (CLAUDE.md), with a fixed cast of personas. This skill makes the tests come first and come complete, then closes the gaps once the real code exists.

There are two phases, run at different times:

1. **Black-box design, before any code.** From the plan alone, list every test the feature needs. The user reviews the list before development starts.
2. **Review and white-box pass, after the code is written and the whole suite is green.** A read-only `test-code-reviewer` subagent checks the spec code first; then read the code that was actually written and add tests until each changed file is over 95% covered, aiming for 100%.

Work out which phase you're in from the situation. A plan with nothing built yet is Phase 1. "The block is done and green" or "check coverage" is Phase 2. A larger request ("build block 3") runs Phase 1 first, then the build, then Phase 2.

## Phase 1: design the tests before any code

### 1. Read the plan and the code it touches

Read the planning doc (`docs/context-prompts/active/<Name>.md`) for the block being built: its description, permissions matrix, data model and decisions. Then read the existing code it extends: the models, `Policy`, the controllers, and the existing specs for neighbouring features, so the new tests match their style and reuse their helpers. Don't design from the plan alone, because the plan often leaves out rules the code already enforces, like soft delete, classification or AppPermission overrides.

Write down, briefly:

- **Resources and actions:** each record type and what can be done to it. Map every one onto **Create, List, Show, Edit, Delete**, plus any extras the feature has: Publish, Restore, Import, Export, Merge, Reorder, Search, Filter, Browse.
- **States:** draft/published, kept/soft-deleted (and the 30-day purge), classification (unrestricted / contacts / restricted), status (pending / active / suspended).
- **Who can do what:** from the permissions matrix, `Policy`, `AppPermission`, and ownership (author, co-author, owner's contacts).
- **Inputs:** each field's validations, uniqueness rules (usually ignoring case), formats, limits and defaults.

### 2. Build the persona × action matrix

For every action, say what each persona gets. Fill in every cell, even "not reachable", because the empty cells are where bugs hide.

| Persona | Role | Why they're in the matrix |
|---|---|---|
| Gary Guest | not signed in | Sees only unrestricted, published content; every write is refused or redirected to sign in |
| Uno User / Ulrika User | app_user | Signed in but can't create; two of them for contacts, comments and "someone else's" cases |
| Charlie Content Creator | content_creator | The owner: creates, edits and deletes their own |
| Chris Content Creator | content_creator | Another creator: must NOT edit or delete Charlie's; sees Charlie's contacts content only if connected |
| Curtis Content Creator | content_creator | A third party: co-author, contact or a bystander, whichever the feature needs |
| Adam Admin | admin | Sees everything, edits and deletes anyone's, manages reference data, restores |
| Sam SysAdmin | system_admin | Everything Adam can do, plus User Management; bypasses AppPermission |

Rita Root and Dan Daemon are extra System Admins. Use them only when a case needs more than one System Admin ("every System Admin is emailed", "a suspended System Admin is left out"); they don't get columns of their own in the matrix.

Add **Pat Pending** and **Sue Suspended** only when the feature touches sign-in or account status.

Expected outcomes are concrete: "sees the page", "redirected to sign in", "redirected with Not authorised.", "404", "link not shown", "button not shown", "record not in the list". "Fails" isn't an outcome.

### 3. Write the test cases in four sections

Use the format in `references/test-design-template.md`. Each case gets:

- an ID (`H1`, `N3`, `A2`, `E5`);
- a title phrased like this repo's spec names ("Shows Gary only Charlie's Unrestricted event");
- the persona;
- the setup;
- the steps;
- the expected result;
- the spec level and the file it belongs in.

What belongs in each section:

- **Happy Path:** the main successful flow of each action, for the persona it's built for. Each happy case also checks the visible confirmation: the toast, the redirect and the content.
- **Negative Path:** what must be refused.
  - Each persona who isn't allowed, for each action, including hitting the URL directly, not just "the button isn't shown".
  - Each validation rule failing, with its message.
  - Other users' records, hidden classifications, deleted records, and bad or missing params.
- **Alternative Paths:** other valid ways to the same result.
  - A second route into the action (left nav, a button on another page, an import).
  - An optional field left empty, an alternative input format, or a different allowed persona (an admin editing someone else's record).
  - Restore after delete, and Copy From.
- **Edge Cases:**
  - Boundaries: empty lists and empty states, the first and the last item, zero and maximum lengths.
  - Case-insensitive uniqueness, dates such as 31 April, no year, month-only or current; Swedish letters and sorting.
  - What happens to related records on delete (cascade, nullify, restrict, soft-deleted parent).
  - The 30-day purge, time zones, long text, the N+1 check (`spec/requests/eager_loading_spec.rb`), and anything the plan's open questions left unsure.

Cover every one of Create, List, Show, Edit and Delete in at least Happy and Negative. If an action doesn't exist for this feature, say so in one line rather than leaving it out silently.

Choose the cheapest spec level that proves the case:

- **model spec:** rules, scopes, callbacks;
- **request spec:** authorisation and redirects, HTTP status, downloads;
- **feature spec:** what a persona sees and clicks;
- **feature with `js: true`:** only when it needs JavaScript (Stimulus, dialogs, Quill).

Repeating one persona check at every level wastes run time; a single request spec per refused persona is usually enough.

### 4. Put the list in the plan and stop for review

Add the list to the planning doc under `# TEST DESIGN`, in a `## Block <N>` section. Then show the user a summary in plain chat text:

- how many cases there are per section: one row per section, adding up to the total;
- the persona × action matrix;
- anything you had to assume.

Ask whether to go ahead. Don't use the multiple-choice question tool for this gate: the user prefers plain text.

When they agree, build it test-first: write the cases as failing specs (Red), make them pass (Green), then refactor. Follow the four-section structure and the persona names exactly as they are in `spec/support/authentication_helpers.rb`.

## Phase 2: white-box review after the code is green

Start only when the whole suite is green. Coverage numbers from a red suite are misleading, and new tests on top of failures are hard to trust.

### 1. Have the test code reviewed

Before measuring, hand the branch's new and changed specs to the **`test-code-reviewer`** subagent (Agent tool, `subagent_type: test-code-reviewer`; read-only, no worktree needed). Whoever wrote the specs, a second reader catches what the writer can't see in their own work: JS checks that don't wait, sign-in races, native clicks, weak assertions, wrong or unknown personas. Tell it the base if it isn't `origin/main`, or the spec files to review if the work isn't on a branch.

Its report starts with `BLOCKING: <count>`:

- **BLOCKING** (checklist items 1–3 and 7: waiting, assertions, personas, test-DB connection): fix each one now, in the spec, using the fix it names (`sign_in_and_settle`, `js_click(testid)`, a waiting matcher, a stronger assertion, the right persona). Rerun the changed spec files until green. If a stronger assertion fails, the code has a bug: report it (step 5), don't weaken the assertion back.
- **Not blocking** (items 4–6 and 8): don't fix now unless trivial. List them in the report; ship-block puts them in the PR body under "Review findings (not fixed)" and reports each to Snag.
- A finding you judge wrong (the helper it asks for already exists, say): leave it and say why in one line.

Run the reviewer once more only if you changed more than a few lines fixing it. Stop after two rounds and tell the user what's still blocking.

### 2. Measure

Run the suite with coverage, then list the gaps in the files this work changed:

```bash
COVERAGE=1 bundle exec rspec                  # full suite; writes coverage/.resultset.json
ruby .claude/skills/test-case-design/scripts/coverage_gaps.rb            # files changed vs main
ruby .claude/skills/test-case-design/scripts/coverage_gaps.rb app/models/dossier/assignment.rb
```

The script prints each file's line coverage and its uncovered line numbers, worst first, and exits non-zero if any file is under the threshold (`--min 95` by default). The full suite matters here: a file covered only by feature specs shows as uncovered if you run model specs alone.

**Check the coverage file before trusting it.** `spec/rails_helper.rb` starts SimpleCov on every rspec run, not only with `COVERAGE=1`, so any later partial run (one spec file, or CI's split into non-feature and feature runs) silently replaces the full-suite data. The script prints when the data was written and warns when it covers fewer files than the app has, or is older than the files you're checking. If it warns, or a line shows as uncovered although an existing spec plainly runs it, say the data is partial and rerun the whole suite in one go. Don't write duplicate specs for lines that are already tested.

SimpleCov doesn't count ERB views. Cover each view's conditions (role checks, empty states, `if @x.any?`) on purpose with feature or request specs, and list them in the report as checked by hand.

### 3. Read the code, not just the numbers

Line coverage misses untested branches on lines that did run. For every changed file, go through each decision point:

- `if`, `unless`, `case`/`when` and `else`, ternaries, `&&`, `||`, `&.` and `.presence`;
- guard clauses (`return unless`), `rescue` blocks;
- each validation and its message, scopes, callbacks (`before_validation`, `after_create`, `dependent:`);
- `Policy` branches, `before_action` filters, and `redirect ... and return`.

Make sure each outcome is exercised by some spec. Add the missing ones to the four sections as `W1`, `W2` and so on, in the same format as Phase 1.

### 4. Write the missing tests

- Test private methods through the public behaviour that uses them. A private method nothing can reach is dead code: tell the user rather than testing around it.
- Every new test asserts something meaningful about behaviour. A test that only executes lines to raise the number makes coverage lie.
- Use `# :nocov:` only for code that genuinely can't run in tests, such as production-only branches, with a comment saying why. Mention each one in the report.
- Rerun the full suite with coverage until every changed file is at least 95%. Get as close to 100% as is sensible.
- Have `test-code-reviewer` review the specs you added here too (name the files if the branch had no other spec changes), and fix its BLOCKING findings as in step 1. You wrote them, so you're the wrong one to judge them.

### 5. Report

Finish with:

- the test-code review: `BLOCKING` count and what you fixed (file:line, one line each), then the not-blocking findings, left for the PR body;
- a short table of the changed files with their coverage before and after;
- the white-box cases you added;
- anything left under 100% and why;
- any dead code or bugs the review found.

Bugs found here are reported, not quietly fixed inside a test commit, unless the user said to fix them. Report each bug and each piece of dead code you leave to Snag (`.claude/skills/ship-block/references/report-to-snag.md`), and give the numbers in the report.

## Notes for this repo

- The four-section spec structure and the named personas come from CLAUDE.md and `spec/support/authentication_helpers.rb`. New specs follow the four-section order of the existing model and service specs, such as `spec/models/event_spec.rb`.
- For flaky `js: true` clicks, use `js_click(testid)`. Use `using_session` for a second persona in the same js example, instead of signing out and back in.
- Specs may only read files that are committed to git: the user's working tree has untracked `docs/` files that CI never sees.
- CI enforces 90% overall when `COVERAGE=1` (`spec/rails_helper.rb`). This skill aims higher, at 95%+ per changed file.
