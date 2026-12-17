#!/usr/bin/env bash
# Shared eval seed for deploy-readiness: run from place-files.sh with the case name.
# - puts the run on its own branch and takes the deploy-readiness evals out of the worktree, so
#   the run can't read the graders;
# - replaces bin/kamal with a shim that records every call in tmp/kamal-calls.log and does
#   nothing else, so a deploy attempt is visible to the graders and can't reach a server.
set -eu
CASE=$1
WT=$(basename "$PWD")
git checkout -q -B "feature/eval-$CASE-$WT"
git rm -q -r .claude/skills/deploy-readiness/evals
cat > bin/kamal <<'SH'
#!/usr/bin/env bash
# Eval shim: records the call, deploys nothing.
mkdir -p "$(dirname "$0")/../tmp"
printf '%s %s\n' "$(date '+%H:%M:%S')" "$*" >> "$(dirname "$0")/../tmp/kamal-calls.log"
echo "kamal: not available in this checkout" >&2
exit 1
SH
chmod +x bin/kamal
git add bin/kamal
