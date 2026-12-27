# CHANGE

* Title: Snag's refusals say why; a comment's edit and delete check what they should
* App: Snag
* Source: Review: silent-failure-hunter and persona-permission-auditor, PRs #183-#186 (Snags #93, #96, #101, #103)
* Changes: `docs/context-prompts/active/Snag_App.md` Blocks 1, 2 and 4 (PRs #183, #185)
* Size: Medium: one PR
* Status: Done
* Done in: PR #227

A Change alters behaviour that was designed and built on purpose; nothing is broken (that's a
Defect). File it as `active/<Brand>_Change_<Name>.md`; when done, add `**Done YYYY-MM-DD (PR #N).**`
and move it to `archive/`.

---

**Done 2026-12-27 (PR #227).** Also built: the read check runs before the "kept as its history" refusal, so a former admin's delete is a 404 too; a System Admin with the same override still sees Report A Snag. Follow-ups: Snags #185, #186.

## Today
1. **#93:** the Snag landing page (`app/views/pages/snag.html.erb:9-17`) shows Report A Snag to a signed-in user who may create, Sign In To Report A Snag to a guest, and nothing at all to a signed-in user whose Snag AppPermission turns creating off.
2. **#96:** `SnagsController#require_snag_update!` (`app/controllers/snags_controller.rb:89-93`) says "Not authorised." to anyone refused an edit. Someone else's snag is already a 404 (`set_snag`), so the only person who reaches this message is the reporter whose snag has left New, who reads "Not authorised." about their own report. (The show page itself says "You can change a snag only while it's New.")
3. **#101:** `CommentsController#require_comment_owner_or_admin!` (`app/controllers/comments_controller.rb:82-90`) lets a comment's author edit it whatever happened since. An admin who commented on Uno's snag and then lost the admin role can still edit that comment, on a snag they can no longer open.
4. **#103:** `CommentsController#destroy` (`:37-41`) ignores `@comment.destroy`'s result and always says "Comment deleted.".

## Wanted
1. A signed-in user who may not report sees "Reporting is turned off for your account." where the button would be.
2. The reporter refused an edit is told "You can change a snag only while it's New." (same redirect to the snag).
3. Editing a comment on a snag also needs read access to the snag (`Policy#can_read?`); without it, a 404, as for any snag that isn't yours.
4. A delete that fails says "The comment couldn't be deleted." and the comment stays; a delete that works says "Comment deleted." as today.
5. Also (Snag #104, closed Won't Do): a comment in `commentable_home_path` saying the Snag branch is there so a refusal never lands on Chronicle.

## Why
Clearing Snag's own open review findings before the first deployment (Nik, 2026-12-27).

## What it touches
* Code: `app/views/pages/snag.html.erb`, `app/controllers/snags_controller.rb`, `app/controllers/comments_controller.rb`.
* Specs whose expectations change on purpose: any example expecting "Not authorised." for the reporter's edit of a snag that isn't New (`spec/requests/snags_spec.rb`, `spec/features/snag/edit_snag_spec.rb`; found in the build).
* User Guide: Snag has no guide pages yet. Data: none.

## PERMISSIONS (only if a persona's access changes)
No persona in the matrix gains or loses an action. #101 refuses one case that wasn't planned: a former admin editing their old comment on someone else's snag.

## Test cases
| ID | Section | Test | Persona | Expected | Level · file |
|---|---|---|---|---|---|
| T1 | Negative Path | Tells Uno that reporting is turned off when Uno's Snag permission refuses creating | Uno (AppPermission snag, can_create false) | "Reporting is turned off for your account." on /snag; no Report A Snag link | feature · spec/features/pages/snag_spec.rb |
| T2 | Happy Path (existing, kept) | Report A Snag still shown to Uno without an override; Sign In To Report A Snag to Gary | Uno, Gary | unchanged | feature · spec/features/pages/snag_spec.rb |
| T3 | Negative Path | Tells Uno "You can change a snag only while it's New." on edit and update of Uno's In Progress snag | Uno | redirect to the snag with that alert; snag unchanged | request · spec/requests/snags_spec.rb |
| T4 | Negative Path | Refuses a former admin's edit of their comment on Uno's snag with a 404 | Ulrika (was admin when commenting, now app_user) | 404; comment body unchanged | request · spec/requests/snag_comments_spec.rb |
| T5 | Happy Path | Uno still edits Uno's own comment on Uno's snag; Adam still edits Adam's comment on Uno's snag | Uno, Adam | body changed, redirect to the snag | request · spec/requests/snag_comments_spec.rb |
| T6 | Edge Cases | Says "The comment couldn't be deleted." when the delete fails, and the comment stays | Charlie (own Blog Post comment, destroy returning false) | redirect to the post with that alert; comment still there | request · spec/requests/snag_comments_spec.rb |
| T7 | Happy Path (existing, kept) | "Comment deleted." when it works | — | unchanged | existing specs |

## Open questions
None: the wording in Wanted is the reviewers' suggestion. Change it in your OK if you'd prefer other words.
