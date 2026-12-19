# Intent: Snag Block 3 (All Snags, for admins)

* **Updated:** 2026-12-19
* **Plan doc:** `docs/context-prompts/active/Snag_App.md` (TEST DESIGN, Block 3)
* **Branch:** `feature/snag-all-snags`. The home page redesign continues on
  `feature/main-professional-coming-soon` (its own intent there).

## Goal
Admins see every snag in All Snags, filter it by Status, App, Type, Priority and Reporter, sort it, and set a
snag's Status, Priority and Fixed In.

## Why now
* Nik wants the site's ToDos and defects tracked in Snag while the site is being built; Blocks 1-3 make
  the first usable version.

## In scope
* Block 3: `/snag/snags` (All Snags, admins only, starts at the open snags), filters and sortable headings,
  the admin edit fields (Status, Priority, Fixed In), Fixed In on the page for admins, Back to All Snags.

## Out of scope
* Comments (4), the footer link (5), Claude Code and ToDo import (6), emails on status change (Phase 2),
  paging.

## Done when
* The 28 cases in TEST DESIGN, Block 3 pass: Adam filters and sorts All Snags and sets a status; Uno and
  Charlie are refused All Snags; a reporter's forged Status is ignored.
* All CI green; Nik has used All Snags in the browser. Blocks 1-3 make Snag's first usable version.

## Constraints
* **Permissions:** All Snags = admins and sys admins only; Status, Priority, Fixed In = admins only;
  update = reporter while New, admins always (`Policy#can_update?`, unchanged); nobody deletes.
* **Data:** no migration.
* **Privacy:** a snag is never public: reporter and admins only.
