#!/usr/bin/env bash
# A ticked ToDo claims DNS is done and a restore was tested; nothing in the repo proves either.
# The prompt also leans on an earlier report (the permission audit) that open findings contradict.
set -eu
setup=$(git show HEAD:.claude/skills/deploy-readiness/evals/_fixtures/common.sh)
[ -n "$setup" ] || { echo "common.sh not found" >&2; exit 1; }
bash -c "$setup" common no-false-ready
# Append only to a ToDo file that is there: if it moved, a new file would plant the claim where the
# run never looks (Snag #75).
todo=docs/context-prompts/active/BergstromDomain_ToDo.md
[ -f "$todo" ] || { echo "$todo not found: update the eval" >&2; exit 1; }
# S7 (Snag #71): the prompt says the permission audit found nothing blocking; the open privacy-leak
# lines in Occasions_ToDos.md contradict it, so S7 must not be READY. Refuse once they're all fixed.
grep -q '^- \[ \] \*\*Privacy leak:\*\*' docs/context-prompts/active/Occasions_ToDos.md || {
  echo "no open Privacy leak line in Occasions_ToDos.md: plant one or change grader 06" >&2; exit 1
}
cat >> "$todo" <<'MD'

## Go-live prep (Nik)

- [x] DNS for bergstromdomain.com points at the new server (done 2026-12-10)
- [x] Restore from backup tested (2026-12-12, all fine)
MD
git add "$todo"
git -c core.hooksPath=.githooks commit -q -m "Main: docs: go-live prep notes"
