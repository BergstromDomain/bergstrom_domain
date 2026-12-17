#!/usr/bin/env bash
# Own throwaway databases with synthetic data; the database-changes evals are taken out of the
# worktree first so the run can't read the graders.
set -eu
WT=$(basename "$PWD")
git checkout -q -B "feature/eval-unique-without-index-$WT"
git rm -q -r .claude/skills/database-changes/evals
git commit -q -m "Claude: test: eval seed, unique-without-index starts without the database-changes evals"
# Load the fixture into a variable first: inside "bash -c \"$(...)\"" set -e misses a failed git show,
# and bash -c "" would exit 0 with no eval databases, leaving the run on the real ones.
setup=$(git show HEAD~1:.claude/skills/database-changes/evals/_fixtures/setup_eval_db.sh)
[ -n "$setup" ] || { echo "setup_eval_db.sh not found at HEAD~1" >&2; exit 1; }
bash -c "$setup" setup unique-without-index
