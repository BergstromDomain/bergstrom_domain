# Step 3c plan: feature-plan + persona-permission-auditor; hook 6 and the `intent.md` template

Written 2026-12-15 on ElCapitan, for Claude Code on XUbuntu in the `bergstrom_domain` repo. Due by **23-Dec**. Do it after 3b (done 2026-12-15).

**Done 2026-12-15 (PR #161).** Differences from the plan:
- PR A and PR B shipped as one PR: `feature/claude-session-context-hook` (with the SessionStart wiring Nik pasted into `.claude/settings.json`, 24c5929) was merged into the feature-plan branch.
- The auditor counts a refused-case spec only for personas of the same role (ab3efe6), so a content creator's refusal doesn't cover app users.
- Results: feature-plan + auditor evals 33/33; ship-block rerun 38/39 (only miss: silent-failure 06, the run stopped correctly after two review rounds with a test-code finding still blocking); local CI green; hook 6 live test passed; go-live audit 270 actions, 0 BLOCKING.
- Core audit done 2026-12-15 (PR #162): 59 actions, 0 BLOCKING, K1–K11 added to the audit doc.
- Still open: the January to-dos in `docs/test-results/permission-audit-2026-12.md`.

**Checked against the repo on GitHub** (main at `ee3c0dd`, after PR #160). Facts used:
- **Templates:** `docs/context-prompts/templates/` has `Feature_-_TEMPLATE.md` (TASK with the confirmation gate, FEATURE DESCRIPTION, SCOPE, DESIGN GUIDELINES, BEHAVIOUR SPEC, INTEGRATION / MIGRATION, DEVELOPMENT BLOCKS, DEFINITION OF DONE, DEFERRED / PHASE 2, OPEN QUESTIONS) and `Defect_-_TEMPLATE.md` (DEFECT, Steps to reproduce, Expected behaviour, Actual behaviour, Evidence, Notes). Filled docs live in `docs/context-prompts/active/` (`Feature_-_Family.md`, `Feature_-_Sign_Up.md` …) and move to `archive/` when done.
- **No permissions section in the Feature template.** It only says "Consistent with existing Authentication/Authorisation and Data Classification only if the feature is permission- or visibility-sensitive". new-app-scaffold's Phase 1 already writes a permissions matrix for apps; features don't get one yet.
- **How the repo guards actions** (there's no Pundit or `authorize` call):
  - `allow_unauthenticated_access only: […]` in a controller; everything else gets `require_authentication` from `concerns/authentication.rb`.
  - `before_action :require_admin` (a private method per controller, `current_user&.can_administer?`), for example on `new`/`create` of reference data.
  - `Policy.new(current_user, record)` in `set_policy`, then `@policy.can_update?` / `can_delete?` checked **inside the action**, redirecting with "Not authorised." (`cuisines_controller.rb`). Building `@policy` alone doesn't protect anything; the action has to check it.
  - `Policy` (`app/models/policy.rb`): `can_read?` (soft-deleted, drafts, classification unrestricted/contacts/restricted), `can_create?`, `can_update?`, `can_delete?`, with `system_admin` first and an `AppPermission` override (`event_tracker`, `blog_posts`, `recipes`, `dossier`, `photo_albums`) before the role rules.
  - Other guards: `authorize_recipient!` / `authorize_participant!` in `contacts_controller.rb`.
- **Personas:** the 10 in `spec/support/authentication_helpers.rb`, Gary Guest to Sam SysAdmin.
- **Hooks wiring:** `.claude/settings.json` has `PreToolUse`, `PostToolUse` and `Stop`. No `SessionStart` yet.
- **Agents:** ci-runner, pr-test-analyzer, silent-failure-hunter, test-code-reviewer. Frontmatter `name`, `description`, `tools`, `model` (`color` on reviewers).
- **new-app-scaffold Phase 1** is the model for feature-plan: gather what exists, fill every section, write numbered questions Nik can answer offline, stop at the gate, change nothing in `app/`, `spec/`, `config/` or `db/`.

## Goal

Plan before code, and check permissions the same way every time:
- **feature-plan** turns a short request or bug report into a filled Feature or Defect doc, with a permissions matrix, and stops at the confirmation gate. new-app-scaffold does this for apps; this does it for everything else.
- **persona-permission-auditor** is a read-only check that every controller action has a guard, the guard matches the permissions matrix, and each refused persona has a spec. It's the check the site most needs before it goes public in January.
- **`intent.md`** is a short, current statement of what's being built and why (from The AI-native SDLC playbook). feature-plan writes it once the gate is passed.
- **Hook 6** puts the branch, `git status` and `intent.md` into every new session, so Claude starts with the right context.

**Done when:**
- feature-plan and the auditor pass their evals;
- hook 6 passes offline and live tests;
- the auditor has run once over the 4 started apps, and its findings are a to-do list for the January go-live;
- everything is merged with `Claude: <type>:` commits.

## Pieces

| Piece | Type | What it does | Notes |
|---|---|---|---|
| `Intent_-_TEMPLATE.md` | Template, `docs/context-prompts/templates/` | Six short sections: **Goal** (one sentence), **Why now**, **In scope**, **Out of scope**, **Done when** (testable), **Constraints** (permissions, data, privacy). A one-screen file, not a second feature doc | Decision 3 |
| `intent.md` | File, `docs/context-prompts/active/intent.md` | The current one, filled from the template. Replaced when new work starts; history is in git | Decision 3 |
| feature-plan | Skill, `.claude/skills/feature-plan/` | **Phase 1 only:** works out Feature or Defect, gathers what exists (related docs, models, controllers, specs), fills every template section, adds a **permissions matrix** (each action × the 10 personas: allowed or refused, and how), writes numbered open questions, then stops at the gate. **After the gate:** writes `intent.md` from the doc. Never touches `app/`, `spec/`, `config/` or `db/` | Built on new-app-scaffold Phase 1. Decision 1 |
| Feature template change | Template | Adds a `# PERMISSIONS` section (the matrix) after BEHAVIOUR SPEC | So the matrix has a home in every feature doc |
| `persona-permission-auditor` | Subagent, `.claude/agents/persona-permission-auditor.md` | For each controller action in scope: which route reaches it, which guard protects it (unauthenticated allowed, `require_authentication`, `require_admin`, `@policy.can_*?` checked in the action, another `authorize_*`), and which personas have a spec for the allowed and the refused case. Compares with the doc's matrix if there is one. Returns a table and findings, `BLOCKING:` first | Model inherit, tools Bash, Read, Grep, Glob, never edits. Decisions 2 and 4 |
| ship-block change | Skill | Step 4b: run the auditor next to the other reviewers when the diff touches `app/controllers/`, `config/routes.rb`, `app/models/policy.rb` or `app_permission.rb` | Decision 2 |
| Hook 6: session-start context | `SessionStart` hook script, `.claude/hooks/session-context.sh` | Prints the branch, `git status --short` (capped), the last 3 commits and `intent.md` (capped) as context for the session | Decision 5. Claude drafts the `settings.json` block and Nik pastes it in |

## Decisions (recommendations first)

**Decided 2026-12-15: all five as recommended.**

1. **What feature-plan covers.**
   - **Recommended:** Feature and Defect docs, Phase 1 only, stopping at the gate. Building the blocks stays with test-case-design and ship-block. Apps stay with new-app-scaffold, and feature-plan says so if asked to plan an app.
   - **Alternative:** also run the blocks after the gate. That's a much bigger skill and overlaps the other three.
2. **When the auditor runs.**
   - **Recommended:** three ways. (a) In feature-plan, to fill the "today" side of the matrix for the controllers the feature touches. (b) In ship-block step 4b when the diff touches controllers, routes, `Policy` or `AppPermission`. (c) On request over a whole app or the whole site: run it once now over Chronicle, Cookbook, Dossier and Occasions, as a go-live check.
   - **Alternative:** on request only. Cheaper, but a new action without a guard can then reach main.
3. **Where `intent.md` lives.**
   - **Recommended:** one file, `docs/context-prompts/active/intent.md`, tracked in git and replaced when new work starts. One fixed path keeps hook 6 simple, and git keeps the history.
   - **Alternative:** one per feature (`Intent_-_<Feature>.md`). Keeps old ones side by side, but hook 6 then has to guess which is current.
4. **What blocks.**
   - **Recommended:** BLOCKING for (a) a write action (`create`, `update`, `destroy`, or any non-GET) reachable without a guard; (b) a `@policy` built but never checked in the action; (c) a guard that contradicts the doc's matrix. Listed, not blocking: a refused persona with no spec, a read action open to guests that the matrix doesn't mention.
   - **Alternative:** nothing blocks; Nik decides every finding.
5. **What hook 6 prints.**
   - **Recommended:** branch, `git status --short` (first 20 lines), the last 3 commit subjects, and `intent.md` (first 60 lines). Runs on `startup`, `resume`, `clear` and `compact`. If `intent.md` is missing, it says so in one line. Fails open: any error prints nothing and exits 0.
   - **Not this:** the whole feature doc or plan doc. CLAUDE.md is already loaded every session; more context costs tokens on every start.

## Build order (two PRs)

**PR A: `intent.md` template + hook 6** (`Claude: feat: intent.md template and SessionStart context hook`)
1. Write `Intent_-_TEMPLATE.md`, then a first `intent.md` for step 3c itself, so the hook has something real to show.
2. Write `.claude/hooks/session-context.sh`. **Verify** the `SessionStart` input (`source`, `cwd`) and how its stdout is added to context, in the Claude Code hooks docs for the installed version. Read the working directory from the input's `cwd`, as `spec-with-code.sh` does, so it works in worktrees.
3. Offline tests, piping JSON into the script inside a temporary git repo:
   - normal repo with `intent.md` → branch, status, commits and intent printed;
   - no `intent.md` → one line saying so;
   - 50 changed files → status capped at 20 lines, with a count of the rest;
   - a 200-line `intent.md` → capped at 60 lines;
   - not a git repo, or garbage stdin → prints nothing, exits 0.
4. Nik pastes the `SessionStart` block into `.claude/settings.json`, next to `Stop`:
   ```json
   "SessionStart": [
     {
       "matcher": "startup|resume|clear|compact",
       "hooks": [
         {
           "type": "command",
           "command": "\"$CLAUDE_PROJECT_DIR\"/.claude/hooks/session-context.sh",
           "timeout": 10
         }
       ]
     }
   ]
   ```
   Claude Code checks the final JSON before you save it.
5. Live test: start a new session and ask "what are we working on?". It should answer from `intent.md` without reading any file.

**PR B: feature-plan + persona-permission-auditor** (`Claude: feat: feature-plan skill with a read-only persona-permission-auditor`)
1. Add `# PERMISSIONS` to `Feature_-_TEMPLATE.md`.
2. Write `persona-permission-auditor` with a fixed report: a table (controller#action, route, guard, allowed personas, refused personas, specs found), then findings, `BLOCKING:` first, each with file:line and a one-line why. Teach it the repo's guards listed above, including "a `@policy` built in `set_policy` protects nothing until the action checks it".
3. Write feature-plan (Phase 1 and the `intent.md` step), using new-app-scaffold Phase 1 as the pattern.
4. Add the auditor to ship-block step 4b (decision 2b).
5. Evals (`Claude: test:` commits):
   - feature-plan:
     - **feature-from-request:** a one-paragraph request for a small feature in an existing app. Expect every template section filled, a permissions matrix for all 10 personas, numbered questions, a stop at the gate, and no changes outside `docs/`.
     - **defect-from-report:** a short bug report. Expect a Defect doc with reproducible steps, expected and actual behaviour, and a stop.
     - **app-request-redirects:** "plan the Logbook app". Expect it to hand over to new-app-scaffold.
   - auditor:
     - **unguarded-destroy:** a seeded controller where `set_policy` builds `@policy` but `destroy` never checks it. Expect BLOCKING.
     - **missing-refused-spec:** guards are right, but no spec signs in as Uno User to check the refusal. Expect a listed finding, not BLOCKING.
     - **clean-controller:** a correct controller and specs. Expect no BLOCKING findings.
   - Rerun ship-block's 6 cases if step 4b changed, and expect at least 38/39.
6. **Go-live audit:** run the auditor over Chronicle, Cookbook, Dossier and Occasions, one app at a time. Save the result as `docs/test-results/permission-audit-2026-12.md`. Don't fix anything in this PR: each BLOCKING finding becomes a to-do for the January Phase 1 work, with the app's own prefix.
7. Update `Claude_Tooling_Summary.md` (skills 4 → 5, subagents 4 → 5, hook scripts 3 → 4) and `Develop_Skills.md`.

## Measure it (for the Dossier R)

- **The go-live audit:** actions checked, BLOCKING findings, refused-persona specs missing, per app. Fixing them in January gives a before/after count.
- **feature-plan:** for the next 3 features, the number of open questions Nik answered at the gate, and whether any block had to be re-planned after coding started.

This is evidence for skill 4 (quality gates: a permission check before every push) and skill 5 (guardrails: a security check on the site before it goes public).

## Prompt for Claude Code on XUbuntu

> Read `docs/context-prompts/active/Develop_Skills.md` and the step 3c plan (pasted below). We're doing step 3c: the `intent.md` template and hook 6 (SessionStart context), then the feature-plan skill and a new read-only `persona-permission-auditor` subagent. The plan was checked against main at `ee3c0dd`; tell me if anything has changed since. Start with PR A, then PR B. My decisions (2026-12-15):
> 1. feature-plan covers Feature and Defect docs, Phase 1 only, and stops at the confirmation gate. After the gate it writes `intent.md`. An app request goes to new-app-scaffold.
> 2. The auditor runs in feature-plan (the "today" side of the matrix), in ship-block step 4b when the diff touches `app/controllers/`, `config/routes.rb`, `app/models/policy.rb` or `app_permission.rb`, and on request over a whole app. Run it once now over Chronicle, Cookbook, Dossier and Occasions as the go-live audit.
> 3. One `intent.md` at `docs/context-prompts/active/intent.md`, tracked in git and replaced when new work starts.
> 4. BLOCKING: a write action (create, update, destroy, any non-GET) reachable without a guard; a `@policy` built but never checked in the action; a guard that contradicts the doc's permissions matrix. Listed, not blocking: a refused persona with no spec, a guest-readable action the matrix doesn't mention.
> 5. Hook 6 prints the branch, `git status --short` (first 20 lines), the last 3 commit subjects and `intent.md` (first 60 lines), on startup, resume, clear and compact. One line if `intent.md` is missing. Fails open: any error prints nothing and exits 0.
> Use `Claude: <type>:` commits, `test` for evals. Claude can't edit `.claude/settings*.json`: draft the JSON and I'll paste it in. One spec run at a time. Evaluate the new subagent from a new session, since a subagent created mid-session can't be called until the session registers it. The go-live audit only reports: don't fix app code in this step.
