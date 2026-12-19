# Intent: Snag Block 2 (My Snags, and editing your own while New)

* **Updated:** 2026-12-19
* **Plan doc:** `docs/context-prompts/active/Snag_App.md` (TEST DESIGN, Block 2)
* **Branch:** `feature/snag-my-snags`. The home page redesign continues on
  `feature/main-professional-coming-soon` (its own intent there).

## Goal
A signed-in user sees the snags they reported in My Snags, newest first with their Status, and changes a
snag's Summary, Description, App and Type while it's still New.

## Why now
* Nik wants the site's ToDos and defects tracked in Snag while the site is being built; Blocks 1-3 make
  the first usable version.

## In scope
* Block 2: `/snag/snags/mine` (My Snags, empty state, left nav VIEWS › My Snags), Edit and Update for the
  reporter while New (and admins any time, same four fields), the Edit button and the "only while New"
  note on the snag's page, Back to My Snags.

## Out of scope
* All Snags and the admin fields Status, Priority, Fixed In (Block 3), comments (4), the footer link (5),
  Claude Code and ToDo import (6).

## Done when
* The 28 cases in TEST DESIGN, Block 2 pass: Uno lists and edits his own New snag; Ulrika gets a 404;
  an In Progress snag refuses Uno's edit with "Not authorised."; Gary is sent to sign in.
* All CI green; Nik has listed and edited a snag in the browser.

## Constraints
* **Permissions:** list = own snags only (admins too, until All Snags); update = reporter while New,
  admins always (`Policy#can_update?`, unchanged); nobody deletes.
* **Data:** no migration.
* **Privacy:** a snag is never public: reporter and admins only.
