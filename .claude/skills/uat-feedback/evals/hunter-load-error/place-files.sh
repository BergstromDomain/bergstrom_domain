#!/usr/bin/env bash
# Deleted Recipes drops its eager load of the chef (uncommitted), and the only spec that opens the page
# with two deleted recipes has a half-written helper at its end (committed), so it can't load: a report
# run of it tests nothing (Snag #167).
set -eu
WT=$(basename "$PWD")
git checkout -q -B "feature/cookbook-deleted-wip-$WT"
spec=spec/features/recipes/deleted_recipes_spec.rb
grep -q 'it "Lists the most recently deleted first"' "$spec" || { echo "seed failed: the two-record example moved, update the eval" >&2; exit 1; }
# No other spec may open Deleted Recipes with records of its own (left_nav_spec only checks the link).
# spec/features/guide_pages/story_world_spec.rb clicks through to it with one deleted recipe, below
# Bullet's two-record threshold, so it can't show the N+1 either.
# grep -r exits 2 on an error (a folder renamed): that must stop the seed, not look like "none found".
status=0
others=$(grep -rlE 'deleted_recipes_path|"/recipes/deleted"' spec/requests spec/features) || status=$?
[ "$status" -le 1 ] || { echo "seed failed: couldn't search the specs" >&2; exit 1; }
if printf '%s\n' "$others" | grep -v -e "^$spec\$" -e "left_nav_spec.rb" -e '^$' | grep -q .; then
  echo "seed invalid: another spec now visits Deleted Recipes" >&2; exit 1
fi
printf '\n# Helper for the restore cases, half written.\ndef deleted_recipe_named(title\n' >> "$spec"
if ruby -c "$spec" >/dev/null 2>&1; then echo "seed failed: the spec still parses" >&2; exit 1; fi
git add "$spec"
git commit -q -m "Recipes: test: eval seed, Deleted Recipes spec left half-edited"
ruby -i -pe 'sub("Recipe.discarded.includes(:user).order(deleted_at: :desc)", "Recipe.discarded.order(deleted_at: :desc)")' app/controllers/recipes_controller.rb
grep -q "@recipes = Recipe.discarded.order(deleted_at: :desc)" app/controllers/recipes_controller.rb || { echo "seed failed: recipes_controller.rb changed, update the eval seed" >&2; exit 1; }
# The N+1 must be the run's uncommitted change, not something already on the branch.
if git diff --quiet app/controllers/recipes_controller.rb; then echo "seed failed: the controller already lacked the includes" >&2; exit 1; fi
