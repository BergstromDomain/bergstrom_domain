# Outstanding ToDos — Chronicle (Blog Posts)

Inconsistencies, cleanup items, and follow-ups noticed during testing or refactoring, specific
to Chronicle. See `BergstromDomain_ToDo.md` for cross-app items.

Add an item as soon as it's spotted, however small. Delete the line once it's actually fixed —
no "resolved" section here, git history already has that record.

## Open

None: the seven items here were imported as Snags #46-#52 and fixed in PR #229 (2026-12-27). Open
Chronicle items live in Snag (app Chronicle).

## TEST DESIGN: refusal specs (Snag #157, specs only)

**Done 2026-12-28 (PR #230).** Built: `new` joined the table; writes go at an Unrestricted post; the AppPermission override cases are Snag #188.

Every Chronicle write and export action, refused for each persona the guards turn away, checking that
nothing changed. One table in `spec/requests/blog_posts_refusals_spec.rb`, in the pattern of
`spec/requests/system_admin/users_spec.rb` (a `requests` hash of lambdas, a "covers every action"
example, `expect_nothing_changed`). Setup: Charlie owns a published Restricted post, a draft and a
soft-deleted post; Chris is a content creator who isn't an author of any of them.

Expected refusals (from the guards in `blog_posts_controller.rb:9-15,136-154` and
`blog_exports_controller.rb:7-8,53-59`):
- Gary: every signed-in action → sign-in page; show and pdf of the Restricted post → Chronicle with
  "You do not have permission to view that blog post."
- Uno: Not authorised. → Chronicle (create, convert_format, deleted, restore, exports) or → the post
  (edit, update, publish, unpublish, destroy); show and pdf → the permission alert.
- Chris (non-author content creator): edit, update, publish, unpublish, destroy → the post with Not
  authorised.; deleted, restore, full export → Chronicle with Not authorised.; show and pdf → the
  permission alert.
- Nothing changed: post count, Charlie's titles, published_at and deleted_at as before, no co-author
  rows added, no file sent (no PDF, CSV or zip content type).

| ID | Section | Test | Persona | Expected |
|---|---|---|---|---|
| R1 | Negative Path | The table covers every action: create, edit, update, publish, unpublish, destroy, deleted, restore, convert_format, show, pdf, export index, csv, pdfs, full | — | keys equal the list |
| R2 | Negative Path | Gary on each action | Gary | sign-in page (show/pdf: permission alert); nothing changed |
| R3 | Negative Path | Uno on each action | Uno | Not authorised. / permission alert; nothing changed |
| R4 | Negative Path | Chris on each action a non-author is refused (not create, convert_format, export index, csv, pdfs) | Chris | Not authorised. / permission alert; nothing changed |
| R5 | Negative Path | Curtis, not a co-author, can't open a Restricted post Charlie and Chris co-wrote, and Filter by Chris doesn't list it for Curtis | Curtis | permission alert; not listed |
| R6 | Alternative Paths | Adam filtering by Chris sees the Restricted post Chris co-wrote with Charlie | Adam | listed |
| R7 | Alternative Paths | Chris can still create, convert a format and download the CSV (the contrast to R4) | Chris | redirect to Chronicle / 200 / CSV without Charlie's Restricted post |

R5 and R6 close the round 2 gaps from PR #229 (no Alternative Paths section in
`spec/requests/blog_posts_spec.rb`; no non-co-author case); they go in that file, the rest in the new one.
No app code changes unless a spec finds a bug, which is then reported first.
