# Snag ToDos

Open to-dos for the Snag app: review findings not fixed, and anything to remember for later blocks.

## Review findings not fixed: feature/snag-app-scaffold (2026-12-19)
- [ ] [3] `spec/features/pages/snag_spec.rb:38` (as of 2b12a03): no example for Sue Suspended or Pat Pending on the public landing page. Fix: add one when Block 1 adds actions, checking they see no Actions section. (pr-test-analyzer)
- [ ] [2] `spec/features/layouts/left_nav_spec.rb:551` (as of 2b12a03): the Snag How To list isn't checked to leave out a guide page hidden from the visitor; the shared `guide_pages_for_section` filter is tested elsewhere. Fix: one example when Snag has its first guide page. (pr-test-analyzer)
- [ ] [2] `spec/features/pages/snag_spec.rb:78` (as of 2b12a03): the guest Edge Case repeats the Happy Path (same as Docket's, in Docket_ToDos.md). Fix: replace it with a real edge case in Block 1. (pr-test-analyzer)

## Review findings not fixed: feature/snag-report (2026-12-19)
- [ ] MEDIUM `app/views/pages/snag.html.erb:8` (as of 2ff9ea3): a signed-in user whose Snag AppPermission revokes create sees no button and no reason. Fix: an `else` line such as "Reporting is turned off for your account." (silent-failure-hunter)
- [ ] [2] `spec/features/snag/report_snag_spec.rb` double-submit example (as of 2ff9ea3): Turbo cancels an earlier submission when a second starts, so the example doesn't prove the disabled button is what stops it. Fix: assert `snag-submit` is `disabled` while the request is in flight. (test-code-reviewer)
- [x] LISTED Pat Pending and Sue Suspended can sign in and report snags, because sign-in doesn't check `User#status` (site-wide, `app/controllers/concerns/authentication.rb`). Nik, 2026-12-19: not an issue for now. Reject no longer crashes for them (it refuses and asks to suspend). (persona-permission-auditor, migration-reviewer) **Done:** Snag #95, fixed in PR #194.

## Review findings not fixed: feature/snag-my-snags (2026-12-19)
- [ ] MEDIUM `app/controllers/snags_controller.rb:58` (as of 39983b3): a reporter refused because their snag isn't New gets the site's usual "Not authorised.", which sounds wrong to the person who reported it; the page they land on does say "You can change a snag only while it's New.". Fix (if wanted): give the reporter that sentence as the alert and keep "Not authorised." for others. Kept as the site's convention for now. (silent-failure-hunter)
- [ ] [6 structure] `spec/features/snag/edit_snag_spec.rb` (as of 39983b3): `set_trix` is copied from report_snag_spec.rb. Fix: move it to `spec/support/trix_helper.rb` and use it from both. (test-code-reviewer)

## Review findings not fixed: feature/snag-all-snags (2026-12-19)
- [x] [4] `app/views/snags/index.html.erb:84` (as of b8e1c86): when every snag is Done or Won't Do, the default All Snags view (Open, nothing chosen) says "No snags match these filters.". Fix: say "No open snags." when no filter was chosen, with an Edge Case in all_snags_spec. (pr-test-analyzer) **Done:** Snag #98, fixed in PR #207.
- [ ] [3] `app/views/snags/_form.html.erb:32` (as of b8e1c86): nothing checks that an admin's Report A Snag form leaves out Status, Priority and Fixed In (the server ignores them on create, which is tested). Fix: a request example, GET new as Adam, no such fields. (pr-test-analyzer)
- [ ] [2] `spec/models/snag_spec.rb:153` (as of b8e1c86): "Refuses a Fixed In over 100 characters" is in Edge Cases; the design has it as N7. Fix: move it to Negative Path. (pr-test-analyzer)

## Review findings not fixed: feature/snag-comments (2026-12-20)
- [ ] LISTED `app/controllers/comments_controller.rb:77` (as of 36d26b5): editing a comment checks only "author or admin", not access to the record, so someone who commented on another user's snag as an admin can still edit that comment after losing the admin role. Fix: for a Snag, also require `Policy#can_read?` on the snag (404 otherwise). (persona-permission-auditor)
- [ ] LISTED `spec/features/blog_posts/comment_blog_post_spec.rb` / `comment_recipe_spec.rb` (as of 36d26b5, existing gaps): no refused-case spec for an app user commenting on an unreadable Blog Post, for a content creator on an unreadable Recipe, or for an app user deleting someone else's Blog Post comment. Fix: one request example each. (persona-permission-auditor)
- [ ] MEDIUM `app/controllers/comments_controller.rb:38` (as of 36d26b5, existing): `destroy` ignores the result of `@comment.destroy` and always says "Comment deleted.". Fix: `destroy!`, or check the result. (silent-failure-hunter)
- [ ] [2] `app/controllers/comments_controller.rb:67` (as of 36d26b5): the Snag branch of `commentable_home_path` can't be reached (someone else's snag is already a 404 before the Policy check). Kept so a refusal never lands on Chronicle. Fix: none needed, or a comment saying so. (pr-test-analyzer)

## Review findings not fixed: feature/snag-report-anywhere (2026-12-20)
- [ ] LISTED `app/controllers/snags_controller.rb:96` (as of 303400e): the Page comes from a hidden form field on create, so a reporter can send any path on this site, not only the page they came from (the model keeps only local paths). Kept: the page has to survive the form round trip and an error re-render. Fix if it matters: sign the path (`MessageVerifier`) in `new` and verify it in `create`. (persona-permission-auditor)
- [ ] MEDIUM `app/models/snag.rb:34` (as of 303400e): a real path over 500 characters is dropped, not cut short. Kept on purpose (TEST DESIGN E2: a cut path would point at the wrong page); now said in the comment. (silent-failure-hunter)
- [ ] [6 structure] `spec/features/snag/report_from_anywhere_spec.rb:28` (as of 303400e): the Page-link and "—" examples only check what the show page renders; a request spec would be cheaper. Kept as feature examples beside the footer click. (test-code-reviewer)
- [ ] [3] `spec/features/snag/report_from_anywhere_spec.rb` (as of 303400e): no Negative Path or Alternative Paths section (those cases are request specs). Fix: an Alternative Path that changes the chosen App and sends the form (needs js for Trix). (pr-test-analyzer)

## Review findings not fixed: feature/snag-claude-code-todos (2026-12-20)
- [x] HIGH `app/services/snag_todo_import_service.rb` skip rule (as of daf1aab): an imported snag is matched on App + Summary, so a new item whose first sentence matches an older one in the same app is skipped, and editing an imported snag's Summary makes the next run import it again. Fix: a stable key (e.g. a `todo_key` digest of file + first line) stored on the snag; needs a migration. (silent-failure-hunter) **Done:** Snag #109, fixed in PR #208.
- [ ] MEDIUM `app/services/snag_todo_import_service.rb` priority_for (as of daf1aab): a bold tag (`**HIGH**`) or a tag after other text gets Medium; a leading `[2026-12-01]` or `[12]` gets High. None in today's files. Fix: allow `**` around the tag, accept only [1]–[10], and show where each Priority came from in the plan. (silent-failure-hunter)
- [ ] MEDIUM `app/services/snag_todo_import_service.rb` items (as of daf1aab): a blank line ends an item, so a second paragraph of a multi-paragraph item is left out (none today; now tested). Fix: carry on after one blank line when the next line is indented. (silent-failure-hunter)
- [ ] [3] `spec/lib/tasks/snag_rake_spec.rb` (as of daf1aab): the dry run's "refused …" lines and an item before any heading (no section, Type Other) aren't asserted. Fix: one example each. (pr-test-analyzer)
