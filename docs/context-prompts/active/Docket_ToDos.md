# Docket ToDos

Open items for the Docket app: review findings not fixed, and things to do in later blocks.

## Review findings not fixed: feature/docket-app-scaffold (2026-12-18)
- [ ] [3] app/models/policy.rb:107 (as of 225aeb9): only `can_create?` is specced for `:docket`. Fix: when Block 1 adds models, add Docket contexts under `can_update?`/`can_delete?` (Uno refused, Charlie refused on Chris's list). (pr-test-analyzer)
- [ ] [2] spec/features/pages/docket_spec.rb:78 (as of 225aeb9): the Edge Cases guest example repeats the Happy Path, which already runs as Gary. Fix: add something only this case proves (no Actions for Gary), or test Pat Pending / Sue Suspended. (pr-test-analyzer, test-code-reviewer)
- [ ] LISTED docs/context-prompts/active/Docket_App.md (as of 225aeb9): the permissions matrix is a Proposal with App User cells open (Q-P1). Fix: settle Q-P1 before Block 1. (persona-permission-auditor)
