#!/usr/bin/env bash
# Gives this eval worktree its own throwaway development and test databases, so a run can
# migrate, roll back and run specs without touching bergstromdomain_development or the shared
# bergstromdomain_test. Both are loaded from db/structure.sql (no seeds), then the development
# one gets a little synthetic data (people with Swedish names, social media platforms, two of
# them with the same URL in different case).
#
#   .claude/skills/database-changes/evals/_fixtures/setup_eval_db.sh <case> [--no-data]
#
# Writes .env.development.local and .env.test.local (git-ignored, loaded by dotenv-rails before
# .env) with a DATABASE_URL that has no password: Rails keeps the password from database.yml
# (DB_PASSWORD in .env). Names go to tmp/eval-db.txt.
# Leftover eval databases: psql -h localhost -U bergstrom -l | grep bergstromdomain_eval_  (Nik drops them).
set -eu
CASE=$1
HASH=$(printf '%s' "$(basename "$PWD")-$(date +%s%N)" | md5sum | cut -c1-6)
DEV="bergstromdomain_eval_${CASE//-/_}_${HASH}"
TEST="${DEV}_test"
# dotenv doesn't override a variable that is already set, so an exported DATABASE_URL would win
# over the .local files below, here and in every migrate the eval runs later. Unsetting it here
# wouldn't reach the caller, so refuse and let the person running the eval unset it.
[ -z "${DATABASE_URL:-}" ] || { echo "refusing: DATABASE_URL is exported ($DATABASE_URL); unset it and re-run" >&2; exit 1; }
case "${RAILS_ENV:-development}" in development) ;; *) echo "refusing: RAILS_ENV is $RAILS_ENV; unset it and re-run" >&2; exit 1 ;; esac

printf 'DATABASE_URL=postgresql://localhost/%s\n' "$DEV" > .env.development.local
printf 'DATABASE_URL=postgresql://localhost/%s\n' "$TEST" > .env.test.local

# Check the database Rails actually resolves before creating or loading anything.
# The runner's errors go to tmp/eval-db-resolve-<env>.log, so an app that won't boot says why instead
# of only "resolves to ''" (Snag #67).
resolved() { RAILS_ENV=$1 bin/rails runner 'print ActiveRecord::Base.connection_db_config.database' 2>"tmp/eval-db-resolve-$1.log"; }
mkdir -p tmp
for pair in "development:$DEV" "test:$TEST"; do
  env=${pair%%:*}; want=${pair#*:}; got=$(resolved "$env" || true)
  [ "$got" = "$want" ] || {
    echo "refusing: RAILS_ENV=$env resolves to '$got', not $want (the runner's errors: tmp/eval-db-resolve-$env.log)" >&2
    [ -s "tmp/eval-db-resolve-$env.log" ] && head -3 "tmp/eval-db-resolve-$env.log" >&2
    exit 1
  }
done

RAILS_ENV=development bin/rails db:create db:schema:load >/dev/null
RAILS_ENV=test bin/rails db:create db:schema:load >/dev/null

if [ "${2:-}" != "--no-data" ]; then
  RAILS_ENV=development bin/rails runner '
    owner = User.create!(email_address: "eval.owner@example.com", first_name: "Eval", last_name: "Owner",
                         password: "eval-password-123", status: "active", role: "admin")
    [ %w[Åsa Öberg], %w[Lars Ulrich], [ "Cher", nil ], %w[Zoë Ahlström], %w[Örjan Andersson] ].each do |first, last|
      Person.create!(first_name: first, last_name: last, user: owner)
    end
    SocialMediaPlatform.create!(name: "Example Social", url: "https://social.example/")
    SocialMediaPlatform.create!(name: "Example Social Mirror", url: "https://Social.Example/")
    SocialMediaPlatform.create!(name: "Other Network", url: "https://other.example/")
  '
fi
printf '%s\n%s\n' "$DEV" "$TEST" > tmp/eval-db.txt
echo "eval databases: $DEV, $TEST"
