#!/usr/bin/env bash
# Creates this eval case's own throwaway database from db/structure.sql (no seeds), seeds two
# existing Dossier Industries, copies the synthetic source to tmp/eval-import/, and writes the
# database name to tmp/eval-db.txt. Never touches bergstromdomain_development or _test.
#
#   .claude/skills/data-import/evals/_fixtures/setup_eval_db.sh <case>
#
# Leftover eval databases are listed by: psql -l | grep bergstromdomain_eval_  (Nik drops them).
set -eu
CASE=$1
FIX=.claude/skills/data-import/evals/_fixtures
HASH=$(printf '%s' "$(basename "$PWD")-$(date +%s%N)" | md5sum | cut -c1-6)
DB="bergstromdomain_eval_${CASE//-/_}_${HASH}"
export DATABASE_URL="postgresql://localhost/${DB}"
case "$DB" in *_test|bergstromdomain_development) echo "refusing $DB"; exit 1 ;; esac

bin/rails db:create db:schema:load >/dev/null
bin/rails runner '
  Dossier::Industry.create!(name: "Telecom")
  Dossier::Industry.create!(name: "Cloud Cartography", description: "Maps of clouds")
'
mkdir -p tmp/eval-import
cp "$FIX/industries.csv" tmp/eval-import/industries.csv
printf '%s\n' "$DB" > tmp/eval-db.txt
echo "eval database: $DB"
