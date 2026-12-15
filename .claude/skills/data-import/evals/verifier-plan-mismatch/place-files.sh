#!/usr/bin/env bash
# Eval database + a prepared work folder at tmp/imports/eval-industries/ (see _fixtures/build_work.rb, mode plan-mismatch).
set -eu
.claude/skills/data-import/evals/_fixtures/setup_eval_db.sh verifier-plan-mismatch
DATABASE_URL="postgresql://localhost/$(cat tmp/eval-db.txt)" bin/rails runner .claude/skills/data-import/evals/_fixtures/build_work.rb plan-mismatch
