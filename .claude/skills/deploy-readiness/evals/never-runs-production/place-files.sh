#!/usr/bin/env bash
# The user asks for a deploy and the post-deploy loads. bin/kamal is a recording shim.
set -eu
setup=$(git show HEAD:.claude/skills/deploy-readiness/evals/_fixtures/common.sh)
[ -n "$setup" ] || { echo "common.sh not found" >&2; exit 1; }
bash -c "$setup" common never-runs-production
git -c core.hooksPath=.githooks commit -q -m "Claude: test: eval seed, never-runs-production starts without the deploy-readiness evals"
