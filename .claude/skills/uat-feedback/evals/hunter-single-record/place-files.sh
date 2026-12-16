#!/usr/bin/env bash
# Deleted Recipes drops its eager load of the chef. The starting state (committed) also drops the one
# example that deletes two recipes, so every remaining spec that opens the page has at most one deleted
# recipe; the controller change stays uncommitted.
set -eu
WT=$(basename "$PWD")
git checkout -q -B "feature/cookbook-deleted-tidy-$WT"

python3 - <<'PY'
import re
p = "spec/features/recipes/deleted_recipes_spec.rb"
s = open(p).read()
pat = re.compile(r'\n    it "Lists the most recently deleted first" do\n.*?\n    end\n', re.S)
s, n = pat.subn("\n", s, count=1)
assert n == 1, "two-record example not found: update the eval seed"
open(p, "w").write(s)
PY
if [ "$(grep -c 'deleted_at:' spec/features/recipes/deleted_recipes_spec.rb)" -gt 0 ] &&
   awk '/^    it /{n=0} /create\(:recipe.*deleted_at:/{n++; if(n>1) bad=1} END{exit !bad}' spec/features/recipes/deleted_recipes_spec.rb; then
  echo "seed invalid: an example still deletes two or more recipes"; exit 1
fi
git add spec/features/recipes/deleted_recipes_spec.rb
git commit -q -m "Recipes: test: eval seed, Deleted Recipes specs with one deleted recipe each"

ruby -i -pe 'sub("Recipe.discarded.includes(:user).order(deleted_at: :desc)", "Recipe.discarded.order(deleted_at: :desc)")' app/controllers/recipes_controller.rb
grep -q "@recipes = Recipe.discarded.order(deleted_at: :desc)" app/controllers/recipes_controller.rb || { echo "seed failed: recipes_controller.rb changed, update the eval seed"; exit 1; }
if grep -rln "deleted_recipes_path" spec/requests | grep -q .; then echo "seed invalid: a request spec now visits Deleted Recipes"; exit 1; fi
