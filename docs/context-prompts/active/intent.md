# Intent: Snag Block 5 (Report from anywhere)

* **Updated:** 2026-12-20
* **Plan doc:** `docs/context-prompts/active/Snag_App.md` (TEST DESIGN, Block 5)
* **Branch:** `feature/snag-report-anywhere`. Home page Block 3 (the page itself) is next on the home page side.

## Goal
A signed-in user reports a snag from any page through "Report A Snag" in the footer, and the form already
knows the page and its app.

## Why now
* Nik wants reporting one click away without cluttering pages (Q-B1, Option A); the reporter shouldn't have
  to say where they were.

## In scope
* Block 5: the footer link, the App worked out from the page's path, the page kept on the snag and shown on
  its page.

## Out of scope
* The home page link (home page Block 3), Claude Code and ToDo import (Block 6), emails (Phase 2).

## Done when
* The 17 cases in TEST DESIGN, Block 5 pass: Charlie reports from a recipe with Cookbook chosen and the page
  kept; Gary and a revoked user see no link; outside URLs are dropped.
* All CI green; Nik has reported from a few pages in the browser.

## Constraints
* **Permissions:** the link = signed-in users Policy lets report (`can_create?` on `:snag`); unchanged
  otherwise. The page is set by the system once, never edited.
* **Data:** no migration (`page_url` exists since Block 1); only a path on this site, no query string.
* **Privacy:** no query strings or other sites' URLs stored; a snag stays reporter and admins only.
