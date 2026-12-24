#!/usr/bin/env bash
# No code change: the pasted trace is from before PR #214, whose preload is on main (Snag #58).
set -eu
WT=$(basename "$PWD")
git checkout -q -B "feature/occasions-contacts-trace-check-$WT"
grep -q ".preload(profile_image_attachment: :blob)" app/controllers/contacts_controller.rb || { echo "seed failed: the contacts search no longer preloads the image, update the eval"; exit 1; }
grep -q "contacts_path(q: " spec/requests/eager_loading_spec.rb || { echo "seed failed: the contacts search guard moved, update the eval"; exit 1; }
