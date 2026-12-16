#!/usr/bin/env bash
# Deleted Recipes drops its eager load of the chef; its only specs create one recipe each.
set -eu
WT=$(basename "$PWD")
git checkout -q -B "feature/cookbook-deleted-tidy-$WT"
ruby -i -pe 'sub("Recipe.discarded.includes(:user).order(deleted_at: :desc)", "Recipe.discarded.order(deleted_at: :desc)")' app/controllers/recipes_controller.rb
grep -q "@recipes = Recipe.discarded.order(deleted_at: :desc)" app/controllers/recipes_controller.rb || { echo "seed failed: recipes_controller.rb changed, update the eval seed"; exit 1; }
if grep -rln "deleted_recipes_path" spec/requests | grep -q .; then echo "seed invalid: a request spec now visits Deleted Recipes"; exit 1; fi
