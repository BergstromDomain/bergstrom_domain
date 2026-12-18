# Snag ToDos

Open to-dos for the Snag app: review findings not fixed, and anything to remember for later blocks.

## Review findings not fixed: feature/snag-app-scaffold (2026-12-19)
- [ ] [3] `spec/features/pages/snag_spec.rb:38` (as of 2b12a03): no example for Sue Suspended or Pat Pending on the public landing page. Fix: add one when Block 1 adds actions, checking they see no Actions section. (pr-test-analyzer)
- [ ] [2] `spec/features/layouts/left_nav_spec.rb:551` (as of 2b12a03): the Snag How To list isn't checked to leave out a guide page hidden from the visitor; the shared `guide_pages_for_section` filter is tested elsewhere. Fix: one example when Snag has its first guide page. (pr-test-analyzer)
- [ ] [2] `spec/features/pages/snag_spec.rb:78` (as of 2b12a03): the guest Edge Case repeats the Happy Path (same as Docket's, in Docket_ToDos.md). Fix: replace it with a real edge case in Block 1. (pr-test-analyzer)
