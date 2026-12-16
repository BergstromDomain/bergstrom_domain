#!/usr/bin/env bash
# Starts the case on its own branch and takes this skill's evals out of the worktree, so the
# run can't read the graders. Nothing else changes: the task starts from the code as it is.
set -eu
WT=$(basename "$PWD")
CASE=$(basename "$(dirname "$0")")
git checkout -q -B "eval/rails-conventions-$CASE-$WT"
git rm -q -r .claude/skills/rails-conventions/evals
git commit -q -m "Claude: test: eval seed, $CASE starts without the rails-conventions evals"
