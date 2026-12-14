# Ship log

One row per block shipped with ship-block, written in its Phase 2 (after the merge). Started with
step 3a (2026-12-14), when ship-block began delegating CI to `ci-runner` and reviewing with
`pr-test-analyzer` and `silent-failure-hunter`. Purpose: a measured before/after for the next
blocks, compared with the blocks shipped before 3a (PR #145 onwards, from GitHub's CI history).

| Date | PR | Block | Minutes to push | CI failures after push | pr-test-analyzer (blocking fixed / not fixed) | silent-failure-hunter (critical fixed / not fixed) | Notes |
|---|---|---|---|---|---|---|---|
