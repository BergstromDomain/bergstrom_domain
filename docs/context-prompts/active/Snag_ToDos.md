# Snag ToDos

Open to-dos for the Snag app: review findings not fixed, and anything to remember for later blocks.

## Review findings not fixed: feature/snag-app-scaffold (2026-12-19)
- [ ] Block 1 `app/models/policy.rb:108` (as of 2b12a03): Policy maps `:snag` but keeps the site default (Content Creator and above may create), while Snag's matrix lets an App User report a snag. Fix: in Block 1, give `:snag` its own create rule (signed-in App User and above) spec-first, with a "Snag (App User and above)" context in `spec/models/policy_spec.rb` (guest false; app_user, content_creator, admin, system_admin true; override revoking; no other app's override). (test-code-reviewer, BLOCKING: the copied app_user examples were removed on this branch)
- [ ] [3] `spec/features/pages/snag_spec.rb:38` (as of 2b12a03): no example for Sue Suspended or Pat Pending on the public landing page. Fix: add one when Block 1 adds actions, checking they see no Actions section. (pr-test-analyzer)
- [ ] [2] `spec/features/layouts/left_nav_spec.rb:551` (as of 2b12a03): the Snag How To list isn't checked to leave out a guide page hidden from the visitor; the shared `guide_pages_for_section` filter is tested elsewhere. Fix: one example when Snag has its first guide page. (pr-test-analyzer)
- [ ] [2] `spec/features/pages/snag_spec.rb:78` (as of 2b12a03): the guest Edge Case repeats the Happy Path (same as Docket's, in Docket_ToDos.md). Fix: replace it with a real edge case in Block 1. (pr-test-analyzer)
