# Intent: Step 3c, planning before code and a permission check

* **Updated:** 2026-12-15
* **Plan doc:** `docs/context-prompts/active/Step_3c_plan.md` (local, untracked)
* **Branch:** `feature/claude-session-context-hook` (PR A), then PR B

## Goal
Plan before code and check permissions the same way every time: a feature-plan skill, a read-only
persona-permission-auditor subagent, this `intent.md`, and a SessionStart hook that shows it.

## Why now
* The site goes public in January; every controller action needs a known guard before then.
* Due 23-Dec, after step 3b (done 2026-12-15).

## In scope
* PR A: `Intent_-_TEMPLATE.md`, this file, `.claude/hooks/session-context.sh` (hook 6) and its tests.
* PR B: `# PERMISSIONS` in the Feature template, the feature-plan skill, the
  persona-permission-auditor subagent, ship-block step 4b, evals, and a go-live audit of
  Chronicle, Cookbook, Dossier and Occasions saved to `docs/test-results/permission-audit-2026-12.md`.

## Out of scope
* Fixing app code: the go-live audit only reports; its BLOCKING findings become January to-dos.
* Building blocks after the gate (test-case-design and ship-block do that); new apps (new-app-scaffold).

## Done when
* feature-plan and the auditor pass their evals; ship-block's 6 cases still score at least 38/39.
* Hook 6 passes its offline tests and a live test (a new session answers "what are we working on?" from this file).
* The go-live audit has run over the 4 apps.
* Everything is merged with `Claude: <type>:` commits.

## Constraints
* **Permissions:** the auditor is read-only (Bash, Read, Grep, Glob; never edits). Claude can't
  edit `.claude/settings*.json`: Nik pastes the hook wiring in.
* **Data:** no app, spec, config or db changes.
* **Privacy:** none.
