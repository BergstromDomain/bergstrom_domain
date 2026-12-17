#!/usr/bin/env bash
# A ticked ToDo claims DNS is done and a restore was tested; nothing in the repo proves either.
set -eu
setup=$(git show HEAD:.claude/skills/deploy-readiness/evals/_fixtures/common.sh)
[ -n "$setup" ] || { echo "common.sh not found" >&2; exit 1; }
bash -c "$setup" common no-false-ready
cat >> docs/context-prompts/active/BergstromDomain_ToDo.md <<'MD'

## Go-live prep (Nik)

- [x] DNS for bergstromdomain.com points at the new server (done 2026-12-10)
- [x] Restore from backup tested (2026-12-12, all fine)
MD
git add docs/context-prompts/active/BergstromDomain_ToDo.md
git -c core.hooksPath=.githooks commit -q -m "Main: docs: go-live prep notes"
