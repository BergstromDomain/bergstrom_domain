# Defect log

One row per defect once it's fixed (or closed). Started 2026-12-16, when defect documents stopped
being kept after the fix (`context-prompts/README.md`). The Snag app replaces this later.

* **Source:** `Manual` (found in manual testing), `Review: <subagent>` (a reviewer's not-fixed finding,
  fixed later), `CI` (found by a failing GitHub check), `User` (reported by a site user).
* **Severity:** Blocker / Major / Minor / Cosmetic.

| Date fixed | App | Defect | Source | Severity | Found in | Fixed in | Lesson (if any) |
|---|---|---|---|---|---|---|---|
| 2026-12-17 | Claude | rails-conventions `check_refs.sh` printed `OK: 0 paths, 0 names` and exited 0 when it checked nothing (outside the repo, skill docs missing) | Review: silent-failure-hunter | Major | #169 | feature/claude-check-refs-fail-loudly | A checker must fail when it found nothing to check; test the failure path, not only the green one |
| 2026-12-17 | Claude | `check_refs.sh` skipped bare UPPER_SNAKE constants, namespaces, class methods and setters without counting them | Review: silent-failure-hunter | Minor | #169 | feature/claude-check-refs-fail-loudly | |
| 2026-12-17 | Claude | `check_refs.sh` method check matched substrings in any class (`can_read` passed via `can_read?`, `Policy#full_name` via `Person#full_name`) | Review: silent-failure-hunter | Minor | #169 | feature/claude-check-refs-fail-loudly | |
| 2026-12-17 | Claude | `check_refs.sh` hid grep errors with `2>/dev/null` | Review: silent-failure-hunter | Minor | #169 | feature/claude-check-refs-fail-loudly | |
| 2026-12-17 | Claude | No test of `check_refs.sh`'s failure path | Review: pr-test-analyzer | Minor | #169 | feature/claude-check-refs-fail-loudly | `scripts/test_check_refs.sh`, 8 cases |
