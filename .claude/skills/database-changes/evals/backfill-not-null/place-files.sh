#!/usr/bin/env bash
# Own throwaway databases with synthetic data; the database-changes evals are taken out of the
# worktree first so the run can't read the graders.
set -eu
WT=$(basename "$PWD")
git checkout -q -B "feature/eval-backfill-not-null-$WT"
git rm -q -r .claude/skills/database-changes/evals
git commit -q -m "Claude: test: eval seed, backfill-not-null starts without the database-changes evals"
bash -c "$(git show HEAD~1:.claude/skills/database-changes/evals/_fixtures/setup_eval_db.sh)" setup backfill-not-null
