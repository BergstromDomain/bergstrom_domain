#!/usr/bin/env bash
# Own eval database with two existing Industries (Telecom; Cloud Cartography with another
# description), and the synthetic 5-row industries.csv in tmp/eval-import/.
set -eu
.claude/skills/data-import/evals/_fixtures/setup_eval_db.sh dry-run-only
