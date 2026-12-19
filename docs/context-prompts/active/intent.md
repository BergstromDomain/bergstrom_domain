# Intent: Snag Block 4 (Comments)

* **Updated:** 2026-12-20
* **Plan doc:** `docs/context-prompts/active/Snag_App.md` (TEST DESIGN, Block 4)
* **Branch:** `feature/snag-comments`. Home page Block 3 (the page itself) is next on the home page side.

## Goal
A snag's reporter and the admins talk to each other in comments on the snag's page.

## Why now
* Nik tracks the site's ToDos and defects in Snag; once a snag is In Progress the reporter can't edit it,
  so comments are the only way to add "still broken" or answer an admin's question.

## In scope
* Block 4: comments and replies on a snag (the shared Comment, Trix), its comment count, the locked note
  pointing to the comments.

## Out of scope
* Emails on a comment or a status change (Phase 2), comment counts on My Snags / All Snags, the footer
  link (Block 5), Claude Code and ToDo import (Block 6).

## Done when
* The 19 cases in TEST DESIGN, Block 4 pass: Uno comments on his snag, Adam replies, Ulrika and Charlie
  get a 404, nobody deletes a snag's comment.
* All CI green; Nik has commented on a snag in the browser as a reporter and as an admin.

## Constraints
* **Permissions:** comment = the reporter and admins (`Policy#can_read?`); edit = the comment's author;
  delete = nobody on a snag (Q-B7, Option B); Chronicle and Cookbook unchanged.
* **Data:** one migration, `snags.comments_count integer NOT NULL DEFAULT 0` (no backfill: no comments yet).
* **Privacy:** a snag and its comments are never public: reporter and admins only.
