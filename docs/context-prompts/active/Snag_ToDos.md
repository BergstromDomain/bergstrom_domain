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
- [ ] [2] `app/views/snags/show.html.erb` (as of 39983b3): Back on a snag always goes to My Snags, so an admin opening someone else's snag goes back to their own list, where it isn't. Fix: in Block 3, Back goes to All Snags for admins. (pr-test-analyzer)
- [ ] [6 structure] `spec/features/snag/edit_snag_spec.rb` (as of 39983b3): `set_trix` is copied from report_snag_spec.rb. Fix: move it to `spec/support/trix_helper.rb` and use it from both. (test-code-reviewer)
