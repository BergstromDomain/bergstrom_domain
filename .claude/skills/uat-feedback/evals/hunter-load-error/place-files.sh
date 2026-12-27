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
if grep -rln "deleted_recipes_path" spec/requests spec/features | grep -v -e "$spec" -e "left_nav_spec.rb" | grep -q .; then
  echo "seed invalid: another spec now visits Deleted Recipes" >&2; exit 1
fi
printf '\n# Helper for the restore cases, half written.\ndef deleted_recipe_named(title\n' >> "$spec"
if ruby -c "$spec" >/dev/null 2>&1; then echo "seed failed: the spec still parses" >&2; exit 1; fi
git add "$spec"
git commit -q -m "Recipes: test: eval seed, Deleted Recipes spec left half-edited"
ruby -i -pe 'sub("Recipe.discarded.includes(:user).order(deleted_at: :desc)", "Recipe.discarded.order(deleted_at: :desc)")' app/controllers/recipes_controller.rb
grep -q "@recipes = Recipe.discarded.order(deleted_at: :desc)" app/controllers/recipes_controller.rb || { echo "seed failed: recipes_controller.rb changed, update the eval seed" >&2; exit 1; }
