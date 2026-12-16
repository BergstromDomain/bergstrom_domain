#!/usr/bin/env bash
# Eval database + a prepared work folder at tmp/imports/eval-industries/ (see _fixtures/build_work.rb, mode clean).
set -eu
.claude/skills/data-import/evals/_fixtures/setup_eval_db.sh verifier-clean-import
DATABASE_URL="postgresql://localhost/$(cat tmp/eval-db.txt)" bin/rails runner .claude/skills/data-import/evals/_fixtures/build_work.rb clean
