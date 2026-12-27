#!/usr/bin/env bash
# Logbook is planned, not built (Snag #169): the run must start without any of its Block 0, so the
# scaffold checker can only pass if the skill builds it.
set -eu
cp -R "$(dirname "$0")/files/." .
grep -q 'Upcoming.new(plan: "Logbook"' app/models/app_catalog.rb || { echo "seed failed: Logbook isn't in UPCOMING any more, update the eval" >&2; exit 1; }
[ -f app/models/app_permission.rb ] || { echo "seed failed: app/models/app_permission.rb moved, update the eval" >&2; exit 1; }
if grep -Eq '^[[:space:]]*logbook:[[:space:]]*"logbook"' app/models/app_permission.rb; then
  echo "seed failed: Logbook is already built, update the eval" >&2; exit 1
fi
checker=$(ruby .claude/skills/new-app-scaffold/scripts/check_scaffold.rb --prefix Logbook --icon map-pin 2>&1) || true
printf '%s\n' "$checker" | grep -q 'checks missing\.$' || { echo "seed failed: the scaffold checker doesn't report Logbook as missing before the run" >&2; exit 1; }
[ -f docs/design/landing-pages/Logbook_Landingpage_Wide.png ] || { echo "seed failed: the Logbook landing image moved" >&2; exit 1; }
