# Ship log

One row per block shipped with ship-block, written in its Phase 2 (after the merge). Started with
step 3a (2026-12-14), when ship-block began delegating CI to `ci-runner` and reviewing with
`pr-test-analyzer` and `silent-failure-hunter`. Step 3b (2026-12-15) added the `test-code-reviewer`
column and the spec-with-code Stop hook (hook 5) column. Step 3c (2026-12-15) added the
`persona-permission-auditor` column. Purpose: a measured before/after for the next
blocks, compared with the blocks shipped before 3a (PR #145 onwards, from GitHub's CI history).

| Date | PR | Block | Minutes to push | CI failures after push | pr-test-analyzer (blocking fixed / not fixed) | silent-failure-hunter (critical fixed / not fixed) | test-code-reviewer (blocking fixed / not fixed) | persona-permission-auditor (blocking fixed / not fixed) | Hook 5 sent back (spec then written?) | Notes |
|---|---|---|---|---|---|---|---|---|---|---|
| 2026-12-16 | #163 | Step 3d PR A: data-import skill + import-verifier subagent | 12 (shipped with PR B) | 0 | 0 / 0 | 0 / 4 MEDIUM | — (no spec changes) | — (no controller changes) | — (no app code) | Evals 36/37; not-fixed findings in `docs/test-results/reference-load-2026-12-16.md` (F6–F9) |
| 2026-12-16 | #164 | Step 3d PR B: reference:load + rehearsal | 12 (shipped with PR A) | 0 | 0 / 8 | 0 / 5 (F1–F5) | 2 / 3 | — (no controller changes) | not recorded | Rehearsal 108 rows + 11 logos; follow-ups F1–F9/T1–T6 in docs/test-results/reference-load-2026-12-16.md |
| 2026-12-16 | #165 | Docs restructuring (docs/design/, future/, templates, Gallery + Snag drafts) | not measured | 0 | — (docs only) | — (docs only) | — (no spec changes) | — (comment-only controller change) | 4 (no: comment-only change; the repeat was a hook bug, fixed in the next PR) | Quick local CI green; reviewers not run (documentation and paths only) |
| 2026-12-16 | #167 | Step 3e PR A: opt-in Bullet report mode (`BULLET_REPORT=<file>`) | 25 | 0 | 0 / 3 | 0 / 0 (1 HIGH + 3 MEDIUM fixed) | 1 / 1 | — (no controller changes) | 0 | Local CI green twice (2275/0; 2052/0, 9 pending); manual terminal check 4/4 PASS; not-fixed findings in BergstromDomain_ToDo.md |
| 2026-12-16 | #166 | Part 2: findings → ToDos, Change docs, defect log, spec-with-code fix | not measured | 0 | — (no app code) | — (no app code) | — (no spec changes) | — (no controller changes) | 0 | Quick local CI green; hook tests 15/15; new evals 5/5 + 5/5 |
| 2026-12-17 | #168 | Step 3e PR B: n-plus-one-hunter subagent, uat-feedback Phase 1/2, go-live N+1 survey | 17 | 0 | 0 / 4 | 0 / 2 | — (no spec changes) | — (no controller changes) | 0 | Local CI green; evals old 23/23, new 21/21; 6 not-fixed findings in docs/context-prompts/active/Claude_ToDos.md |
| 2026-12-17 | #169 | Step 3f: rails-conventions skill, CLAUDE.md cut 257 → 169 | 11 | 0 | 0 / 1 | 0 / 4 (1 HIGH + 3 MEDIUM) | — (no spec changes) | — (no controller changes) | 0 | Local CI green (2275/0; 2052/0, 9 pending); evals 46/46 (baseline 46/46), regression 10/10 + 8/8; the 5 not-fixed findings fixed in the next PR |
| 2026-12-17 | #170 | check_refs.sh fails loudly, per-class method check, skipped count, test_check_refs.sh (12 cases) | not measured | 0 | — (no app code; its 1 finding fixed) | 0 / 0 (round 2: 3 MEDIUM fixed) | — (no spec changes) | — (no controller changes) | 0 | Quick local CI green; test_check_refs.sh 12/12; Nik ran the 3 manual checks |
