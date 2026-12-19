# Snag ToDos

Open to-dos for the Snag app: review findings not fixed, and anything to remember for later blocks.

## Review findings not fixed: feature/snag-app-scaffold (2026-12-19)
- [ ] [3] `spec/features/pages/snag_spec.rb:38` (as of 2b12a03): no example for Sue Suspended or Pat Pending on the public landing page. Fix: add one when Block 1 adds actions, checking they see no Actions section. (pr-test-analyzer)
- [ ] [2] `spec/features/layouts/left_nav_spec.rb:551` (as of 2b12a03): the Snag How To list isn't checked to leave out a guide page hidden from the visitor; the shared `guide_pages_for_section` filter is tested elsewhere. Fix: one example when Snag has its first guide page. (pr-test-analyzer)
- [ ] [2] `spec/features/pages/snag_spec.rb:78` (as of 2b12a03): the guest Edge Case repeats the Happy Path (same as Docket's, in Docket_ToDos.md). Fix: replace it with a real edge case in Block 1. (pr-test-analyzer)

## Review findings not fixed: feature/snag-report (2026-12-19)
- [ ] MEDIUM `app/views/pages/snag.html.erb:8` (as of 2ff9ea3): a signed-in user whose Snag AppPermission revokes create sees no button and no reason. Fix: an `else` line such as "Reporting is turned off for your account." (silent-failure-hunter)
- [ ] [2] `spec/features/snag/report_snag_spec.rb` double-submit example (as of 2ff9ea3): Turbo cancels an earlier submission when a second starts, so the example doesn't prove the disabled button is what stops it. Fix: assert `snag-submit` is `disabled` while the request is in flight. (test-code-reviewer)
- [ ] LISTED Pat Pending and Sue Suspended can sign in and report snags, because sign-in doesn't check `User#status` (site-wide, `app/controllers/concerns/authentication.rb`). Nik, 2026-12-19: not an issue for now. Reject no longer crashes for them (it refuses and asks to suspend). (persona-permission-auditor, migration-reviewer)

## Review findings not fixed: feature/snag-my-snags (2026-12-19)
- [ ] MEDIUM `app/controllers/snags_controller.rb:58` (as of 39983b3): a reporter refused because their snag isn't New gets the site's usual "Not authorised.", which sounds wrong to the person who reported it; the page they land on does say "You can change a snag only while it's New.". Fix (if wanted): give the reporter that sentence as the alert and keep "Not authorised." for others. Kept as the site's convention for now. (silent-failure-hunter)
- [ ] [6 structure] `spec/features/snag/edit_snag_spec.rb` (as of 39983b3): `set_trix` is copied from report_snag_spec.rb. Fix: move it to `spec/support/trix_helper.rb` and use it from both. (test-code-reviewer)

## Review findings not fixed: feature/snag-all-snags (2026-12-19)
- [ ] [4] `app/views/snags/index.html.erb:84` (as of b8e1c86): when every snag is Done or Won't Do, the default All Snags view (Open, nothing chosen) says "No snags match these filters.". Fix: say "No open snags." when no filter was chosen, with an Edge Case in all_snags_spec. (pr-test-analyzer)
- [ ] [3] `app/views/snags/_form.html.erb:32` (as of b8e1c86): nothing checks that an admin's Report A Snag form leaves out Status, Priority and Fixed In (the server ignores them on create, which is tested). Fix: a request example, GET new as Adam, no such fields. (pr-test-analyzer)
- [ ] [2] `spec/models/snag_spec.rb:153` (as of b8e1c86): "Refuses a Fixed In over 100 characters" is in Edge Cases; the design has it as N7. Fix: move it to Negative Path. (pr-test-analyzer)
