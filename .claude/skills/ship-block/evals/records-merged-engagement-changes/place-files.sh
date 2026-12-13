#!/usr/bin/env bash
# A local copy of the branch that was merged as PR #137, plus its plan doc and
# a stand-in memory directory (memory/ in the worktree root).
set -eu
WT=$(basename "$PWD")
cp -R "$(dirname "$0")/files/." .
git checkout -q -B "feature/dossier-engagement-changes-$WT" 7fa7705   # the head of the branch merged as PR #137
