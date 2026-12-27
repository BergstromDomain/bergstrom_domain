#!/usr/bin/env bash
# Logbook is planned, not built (Snag #169): the run must start without any of its Block 0.
set -eu
cp -R "$(dirname "$0")/files/." .
grep -q 'Upcoming.new(plan: "Logbook"' app/models/app_catalog.rb || { echo "seed failed: Logbook isn't in UPCOMING any more, update the eval" >&2; exit 1; }
! grep -q 'logbook: "logbook"' app/models/app_permission.rb || { echo "seed failed: Logbook is already built, update the eval" >&2; exit 1; }
[ -f docs/design/landing-pages/Logbook_Landingpage_Wide.png ] || { echo "seed failed: the Logbook landing image moved" >&2; exit 1; }
