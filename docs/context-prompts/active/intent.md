# Intent: Snag Block 1 (report a snag)

* **Updated:** 2026-12-19
* **Plan doc:** `docs/context-prompts/active/Snag_App.md` (TEST DESIGN, Block 1)
* **Branch:** `feature/snag-plan` (plan); Block 1 on its own branch after the test design is agreed.
  The home page redesign continues on `feature/main-professional-coming-soon` (its own intent there).

## Goal
A signed-in user reports a snag (Summary, Description with screenshots, App, Type) and lands on its page
with a toast; Status starts New and Priority Medium.

## Why now
* Nik wants the site's ToDos and defects tracked in Snag while the site is being built, and Snag is one of
  the five Personal apps that must be ready before the first deploy.

## In scope
* Block 1: the Snag model, the Policy change (any signed-in user may create in Snag), new/create/show,
  Trix with image upload, the landing page button and left nav ACTIONS.

## Out of scope
* My Snags, All Snags, editing (Blocks 2-3), comments (4), the footer link (5), Claude Code and ToDo
  import (6), the sign-up report and emails (Phase 2).

## Done when
* Uno reports a snag and sees it with "Snag #N reported"; Gary is sent to sign in; Ulrika gets a 404 on
  Uno's snag; Adam sees it with its Priority (the 35 cases in TEST DESIGN, Block 1).
* All CI green; Nik has reported a snag in the browser, with a pasted screenshot.

## Constraints
* **Permissions:** create = any signed-in user (AppPermission can revoke); read = reporter or admin;
  nobody deletes.
* **Data:** new `snags` table (migration), ActionText rich text and Active Storage blobs for screenshots.
* **Privacy:** a snag is never public: reporter and admins only.
