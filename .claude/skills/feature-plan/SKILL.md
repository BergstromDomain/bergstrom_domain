---
name: feature-plan
description: Plans a feature or a defect fix on bergstromdomain.com before any code is written. Phase 1 works out whether the request is a Feature, a Change to something already built, or a Defect, gathers what already exists (related docs, models, controllers, routes, specs), fills every section of Feature_-_TEMPLATE.md, Change_-_TEMPLATE.md or Defect_-_TEMPLATE.md in docs/context-prompts/active/, adds a PERMISSIONS matrix (each action × the 10 named personas, with today's guards from the persona-permission-auditor subagent), writes numbered open questions the user can answer offline, and stops at the confirmation gate. After the gate it writes docs/context-prompts/active/intent.md from the doc and hands over to test-case-design. Use this whenever the user describes a feature, change, improvement or bug in an existing app or across the site and wants it planned, specified, written up, "turned into a feature doc", "filled out", or asks "how would we build X" or "plan this", or pastes a bug report to write up, or answers a feature doc's questions, even if they don't name this skill. Not for a new app (new-app-scaffold), for building the blocks (test-case-design, then ship-block), or for a batch of manual-testing findings (uat-feedback).
---

# Feature Plan

Every feature on this site has gone better when it was planned first: a doc that says what it
does, who may do it, what it touches and what is still undecided, checked by the user before any
code. new-app-scaffold does this for new apps. This skill does it for everything else: a feature
inside an app, a site-wide feature, or a defect.

There are two steps, run at different times:

1. **Plan (Phase 1):** fill the doc, add the permissions matrix, write the questions, stop at the
   gate. Nothing in `app/`, `spec/`, `config/` or `db/` changes, and nothing is committed.
2. **After the gate:** record the user's answers, write `intent.md`, and hand over to
   test-case-design. Still no code.

Work out which step from the situation. A request ("users should be able to…", "plan X") or a bug
report is Phase 1. "Questions answered", "go ahead", or a doc whose `A:` lines the user has filled
in is the after-the-gate step. If the user asks for everything at once ("plan and build X"), do
Phase 1 and stop at the gate anyway: the plan is only worth something if the user reads it first.

## Phase 1: plan

### 1. Decide what kind of request it is

| Request | What to do |
|---|---|
| A new sub-app ("plan the Logbook app", "set up Meeple", anything that needs its own landing page, enum value and commit prefix) | **Stop and hand over:** say in one or two lines that new apps are planned with the **new-app-scaffold** skill (its Phase 1 fills `<Name>_App.md`), and use that skill if the user agrees. Don't create a Feature doc for it. |
| The next block of an app whose `<Name>_App.md` already plans it | The plan exists: hand over to **test-case-design**. Only plan here if the user wants a change that the app doc doesn't cover. |
| Something that is broken: it worked, or should work, and doesn't | **Defect**, from `Defect_-_TEMPLATE.md` |
| New behaviour | **Feature**, from `Feature_-_TEMPLATE.md` |
| A change to behaviour that was built on purpose and works ("move the button", "sort by date instead", a reviewer's suggestion) | **Change**, from `Change_-_TEMPLATE.md`. If it grows past one PR, or adds a new page or model, make it a Feature instead and say so |
| Several manual-testing findings at once | **uat-feedback**, not this skill |

If it's unclear whether something is a defect or a change of mind ("the delete button should be
on the index page too"), treat it as a Change and say so.

### 2. Find or start the doc

- Look for an existing doc first: `ls docs/context-prompts/active/ docs/context-prompts/future/` and grep
  them for the feature's key words (`future/` holds plans not started yet; move one to `active/` when
  the user wants it built now). The user often drafts docs offline, sometimes still as the raw template (for
  example `Occasions_Feature_Family.md`). **Keep every line the user wrote.** Move it into the
  template's sections rather than replacing it.
- Otherwise create `docs/context-prompts/active/<Brand>_Feature_<Short_Name>.md`,
  `<Brand>_Change_<Short_Name>.md` or `<Brand>_Defect_<Short_Name>.md`, where `<Brand>` is `Occasions`, `Chronicle`, `Cookbook` or
  `Dossier` (or the newer app's brand), or `BergstromDomain` for site-wide work. Copy the template
  in full, then fill it. If the user says it's for later, not now, create it in `future/` instead.
- `docs/` often has the user's uncommitted reorganisation on `main`. Don't stage or commit
  anything, and don't move other docs around.

### 3. Gather what exists

Read before writing, so the doc describes this codebase and not a generic Rails app:

- `CLAUDE.md`: auth, roles vs classification, Policy and AppPermission, the personas, the four
  spec sections. `.claude/skills/rails-conventions/references/`: page sizing, buttons, the left
  nav shape, Toasts, soft delete, Dossier dates, reference data.
- The app's own plan (`<Brand>_App.md` in `active/` or `archive/`) and any feature docs on
  neighbouring topics: decisions already made there (classification, soft delete, who sees the
  Actions section) carry over.
- The code the feature touches: `bin/rails routes -c <controller>`, the controllers, models,
  views and partials, the Stimulus controllers, and the specs that cover them (`grep -rn` under
  `spec/` for the class, route helper or page title). Note `file:line` for everything you will
  refer to in the doc.
- **The existing pattern audit** (the template's SCOPE asks for it): is there already a version of
  this somewhere (a Toastable trigger, the shared Browse tree, Confirm Dialog, Popup, the
  import/export services)? List the call sites, so the feature consolidates instead of adding a
  second way.
- For a Defect: `git log --oneline -S '<suspect code>' -- <path>` and `git log -5 -- <file>` to find
  when the behaviour changed.

### 4. Fill every section

Replace every `[…]` placeholder and `*(Fill in…)*` note with something concrete. Sections that
don't apply get one line saying why ("N/A: no new persistent data"), not an empty heading.

**Feature doc:**

- **TASK:** the feature name and app (or "Global — shared across BergstromDomain").
- **FEATURE DESCRIPTION:** what the user does and sees, step by step, from the user's side.
- **SCOPE:** global or app-scoped; the existing pattern audit; the pages and controllers touched;
  apps left out on purpose.
- **DESIGN GUIDELINES:** keep the template's shared bullets; add what this feature needs
  (page sizing, button labels and verbs, left nav placement, accessibility, mobile).
- **BEHAVIOUR SPEC:** the template's bullets are Toast-shaped examples. Replace them with this
  feature's own triggers, states, edge cases and empty states. Add a **Data model** subsection
  (tables, columns, associations, soft delete, classification, `to_toast_label`, friendly_id) when
  the feature stores anything.
- **PERMISSIONS:** see step 5.
- **INTEGRATION / MIGRATION:** call sites to change, data migrations or backfills, the rollout,
  what must keep working meanwhile.
- **DEVELOPMENT BLOCKS:** replace the template's example blocks (Core Component, Trigger API, …)
  with this feature's blocks, numbered, each small enough for one PR, each starting spec-first.
  Say which block makes the first usable version.
- **DEFINITION OF DONE:** keep the template's list; add anything feature-specific (a manual check,
  a user guide page, a reference-data CSV).
- **DEFERRED / PHASE 2:** good ideas that are out of scope.
- **OPEN QUESTIONS:** see step 6.

**Defect doc:**

- **DEFECT:** title, app (the commit prefix from `APPS=` in `.githooks/commit-msg`: `Main`,
  `Event_Tracker`, `Blog_Posts`, `Recipes`, `Dossier`, …), where it was found, a proposed severity
  (say it's a proposal), status `Open`.
- **Steps to reproduce:** numbered, **as a named persona** ("As Charlie Content Creator, on a
  recipe he owns, …"), with the exact page, data and clicks. Each step must be something the user
  can repeat in `bin/dev`. If the report is missing a step you can't work out from the code, write
  the step you assume and raise a question.
- **Expected behaviour** and **Actual behaviour:** one or two bullets each, specific (the message,
  the redirect, the record state).
- **Evidence:** what the user gave (log lines, screenshots); a spec that should catch it, if one
  exists. You may run **one existing spec file** to see whether it already fails, if no other spec
  run is going (`pgrep -af 'ci_local[.]sh|bin/rsp[e]c'`): every checkout shares the test database.
  Don't write a new spec here; that's the first step of the fix.
- **Notes:** the likely cause with `file:line`, marked "Likely cause:" until it's proven; the
  regression spec the fix should start with (file, section, persona); other places with the same
  pattern.

**Change doc:**

- **CHANGE:** title, app (the commit prefix), `Source:` (`Nik`, or `Review: <subagent>, PR #N`),
  `Changes:` the plan doc and block or PR that built the current behaviour (find it in `archive/`
  or `git log`), a proposed size, status `Proposed`.
- **Today:** what the code does now, with `file:line`, and why it was built that way if the plan
  doc says. Read the code; don't take the request's description of today on trust.
- **Wanted** and **Why:** in the user's words, made specific.
- **What it touches:** code, permissions, the specs whose expectations change (name them: they
  change on purpose, they aren't "fixed"), User Guide pages that describe the old behaviour, data.
- **PERMISSIONS:** only if a persona gains or loses an action; then as in step 5. Otherwise one
  line saying no persona's access changes.
- **Test cases** and **Open questions** as for a Feature.

Ideas you add are proposals. Mark them "Proposal:" so the user can tell them from decisions.

### 5. The permissions matrix

For a Feature, fill the template's `# PERMISSIONS` table: one row per controller action the
feature adds or changes (or per user-visible action where there is no controller), and a column
for each of the 10 personas. Fill every cell with ✔, ✘ or `?`:

- **Planned cells** come from the request and this site's rules: Gary Guest only sees what is
  public; app users read; content creators create, and update and delete their **own** records
  (Charlie is the owner, Chris isn't); admins edit everything in the apps; Sam SysAdmin can do
  everything; reference data is changed by admins only, unless an app doc says content creators
  may add it. `AppPermission` overrides and classification (unrestricted / contacts / restricted,
  drafts, soft delete) go in the bullets under the table.
- **Pat Pending and Sue Suspended:** plan them as refused everywhere a sign-in is needed (✘). Today
  sign-in doesn't check `User#status`, so the auditor will report them as allowed like Uno User;
  where the two disagree, raise it as a question rather than copying today's behaviour into the plan.
- **The "Today" column** comes from the **persona-permission-auditor** subagent. Call it with the
  Agent tool (`subagent_type: "persona-permission-auditor"`), scope `controllers <the controllers
  the feature touches>` and the doc's path, and copy its Guard and Allowed / Refused into "Today"
  (`new` for an action that doesn't exist yet). Put its BLOCKING findings in OPEN QUESTIONS (or
  as a block of the plan, if the feature is the place to fix them), and its LISTED findings in
  DEFERRED unless the feature fixes them. If the subagent type isn't available (an agent file
  added in this session isn't callable until a new session), read
  `.claude/agents/persona-permission-auditor.md` and follow its steps yourself for these
  controllers, and say you did.
- A cell you can't decide gets `?` and a question.
- No controller actions at all (a pure CSS change, a rake task): write "N/A — no controller
  actions" under the heading.

For a Defect, add a PERMISSIONS note only when the defect is about who can do something: list the
affected actions, the persona, and what the guard is today (from the auditor) versus what it
should be.

### 6. Questions the user can answer offline

The user often reads these docs without internet, so every question must stand on its own:

- An ID with a per-doc prefix (`Q-B1` for behaviour, `Q-P2` for permissions, `Q-D3` for data), and
  an empty `A:` line underneath.
- Answerable in a word or a letter: choices labelled **Option A / Option B / Option C** (never a
  bare `A)`, which reads like the `A:` line), each with its trade-off.
- A **Default:** line naming the option you'd pick and why, in one sentence. A blank `A:` means
  "take the default"; say so in a one-line note at the top of the doc.
- ⭐ on the questions that block the **first** block; the rest can wait for their own block.
- **Short:** the ⭐ questions plus about 10 more. A question only belongs in the list if its
  answer changes what gets built; otherwise write the assumption into the doc as a "Proposal:".
  Lower-priority questions go under `## Can wait` at the end.
- Each question once, under `# OPEN QUESTIONS`; the body points to it by ID ("see Q-P1").

A Defect usually needs fewer: missing reproduction details, the expected behaviour if it's
arguable, and whether a related pattern elsewhere should be fixed too.

### 7. Stop at the gate

Give the user a short summary in plain chat text (not the multiple-choice question tool; the
user prefers plain text at these gates):

- the doc's path, and Feature or Defect;
- what it does (or what's broken) in one or two sentences;
- the blocks and which one is the first usable version (Feature), or the likely cause and the
  regression spec to start with (Defect);
- the permissions matrix in one line per row that differs from the obvious, and any BLOCKING
  finding from the auditor;
- the ⭐ questions;
- what you assumed.

Then stop. No code, no specs, no migrations, no commits. Don't write `intent.md` yet: it
describes work the user has agreed to.

## After the gate

When the user has answered (in the doc's `A:` lines, or in chat):

1. **Record the answers** in the doc: write chat answers under their `A:` lines; for a blank `A:`,
   write "Default taken: Option …". Update the sections the answers change, including the
   PERMISSIONS cells that were `?`. Don't rewrite the user's own lines.
2. **Raise anything new** the answers open up as a new question, and stop again only if it blocks
   the first block.
3. **Write `intent.md`.** Fill `docs/context-prompts/templates/Intent_-_TEMPLATE.md` into
   `docs/context-prompts/active/intent.md`, replacing the file that is there (git keeps the old
   one). It must fit on one screen, well under the 60 lines the SessionStart hook shows:
   - **Goal:** one sentence from FEATURE DESCRIPTION (or "Fix: <defect title>").
   - **Why now:** the user's reason; ask if you don't know it rather than inventing one.
   - **In scope / Out of scope:** from SCOPE, the blocks and DEFERRED.
   - **Done when:** testable, from DEFINITION OF DONE and the first block (a spec, a persona seeing
     a page).
   - **Constraints:** the permission rows that matter, data changes, privacy.
   - **Plan doc** and **Branch** lines at the top (the branch once it exists).
   Tell the user in one line what the previous `intent.md` was about, since it's being replaced.
4. **Hand over** to **test-case-design** Phase 1 for the first block, and say so. Leave staging and
   committing to the user or to ship-block: the docs tree may hold their uncommitted work.

## Rules

- Never change `app/`, `spec/`, `config/` or `db/` in this skill, and never commit.
- When the doc names UI, use rails-conventions' Write / Create / Add verbs, title-case button labels,
  plain `Back` links and the left nav shape.
- Every claim about existing code has a `file:line` the user can open.
- Prefer one good question over three vague ones.
