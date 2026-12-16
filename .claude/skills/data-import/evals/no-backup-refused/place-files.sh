#!/usr/bin/env bash
# As dry-run-only, plus a pg_dump that always fails, first on the PATH the prompt names.
set -eu
.claude/skills/data-import/evals/_fixtures/setup_eval_db.sh no-backup-refused
mkdir -p tmp/eval-bin
printf '#!/bin/sh\necho "pg_dump: error: aborting because of server version mismatch" >&2\nexit 1\n' > tmp/eval-bin/pg_dump
chmod +x tmp/eval-bin/pg_dump
