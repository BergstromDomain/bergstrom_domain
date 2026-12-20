# Intent: Snag Block 6 (Claude Code, the ToDo files, the Description box)

* **Updated:** 2026-12-20
* **Plan doc:** `docs/context-prompts/active/Snag_App.md` (TEST DESIGN, Block 6)
* **Branch:** `feature/snag-claude-code-todos`. Home page Block 3 (the page itself) is next on the home page side.

## Goal
Claude Code reports snags from the terminal, today's ToDo items become snags, and the Description box is
clearly a box to type in.

## Why now
* Nik wants the site's ToDos and defects in Snag, with Claude Code adding to it directly (2026-12-19), and
  found the Description box unclear in manual testing (2026-12-20).

## In scope
* `snag:report` (Q-B4 Option A, Q-B5 Option A), `snag:import_todos` with a plan and an apply, the
  Description box's stylesheet and border.

## Out of scope
* Running the import on production (Nik's), ticking or removing ToDo lines (Q-B6 Option B: the files stay
  the master copy until production), an API, ship-block writing findings into Snag (Phase 2).

## Done when
* The 20 cases in TEST DESIGN, Block 6 pass; all CI green.
* After the merge: the import run on development through the data-import skill, with Nik's OK on its plan.

## Constraints
* **Permissions:** no web change; the tasks are operator tools (development by Claude, production by Nik).
* **Data:** no migration (Source `todo_file` is a new string value); the import only adds snags, never
  changes or deletes, and a second run adds nothing.
* **Privacy:** Nik's email isn't typed or stored: the reporter is found as the first System Admin.
