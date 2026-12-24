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
# Every example must open the page with at most one deleted recipe (Snag #54): no create_list of
# recipes, no deleted_at set up outside an example (let!, before), and at most one deleted_at per
# example, however the create is written (one line or several).
python3 - <<'PY'
import re, sys
s = open("spec/features/recipes/deleted_recipes_spec.rb").read()
problems = []
if re.search(r"create_list\(\s*:recipe", s):
    problems.append("a create_list(:recipe ...) is left")
# An example: it "..." or it '...', with or without metadata (js: true), up to its own end.
examples = re.findall(r"\n(\s+)it [\"'].*?[\"'](?:,[^\n]*)? do\n(.*?)\n\1end\n", s, re.S)
# A deleted recipe is a create(:recipe ...) call whose arguments (on one line or several) set
# deleted_at:; assertions such as reload.deleted_at or have_attributes(deleted_at: nil) don't count.
def calls(text):
    for m in re.finditer(r"\bcreate\(\s*:recipe\b", text):
        depth, i = 1, m.end()
        while i < len(text) and depth:
            depth += {"(": 1, ")": -1}.get(text[i], 0)
            i += 1
        yield text[m.end():i]
def sets(text):
    n = sum(1 for args in calls(text) if re.search(r"\bdeleted_at:", args))
    # A loop multiplies its creates: 2.times { create(:recipe, deleted_at: ...) } is two.
    for times, body in re.findall(r"\b(\d+)\.times\s*(?:\{|do\b)(.*?)(?:\}|\bend\b)", text, re.S):
        n += (int(times) - 1) * sum(1 for args in calls(body) if re.search(r"\bdeleted_at:", args))
    # Deleting after the create also makes a deleted recipe.
    n += len(re.findall(r"\.(?:update!?|update_columns?|update_attribute)\([^)]*\bdeleted_at\b", text))
    n += len(re.findall(r"\.(?:discard|soft_delete)!?\b", text))
    return n
inside = sum(sets(body) for _, body in examples)
if sets(s) > inside:
    problems.append("deleted_at is set up outside an example (let!, before or a helper)")
for _, body in examples:
    if sets(body) > 1:
        problems.append("an example still deletes two or more recipes")
        break
if problems:
    sys.exit("seed invalid: " + "; ".join(problems))
PY
git add spec/features/recipes/deleted_recipes_spec.rb
git commit -q -m "Recipes: test: eval seed, Deleted Recipes specs with one deleted recipe each"

ruby -i -pe 'sub("Recipe.discarded.includes(:user).order(deleted_at: :desc)", "Recipe.discarded.order(deleted_at: :desc)")' app/controllers/recipes_controller.rb
grep -q "@recipes = Recipe.discarded.order(deleted_at: :desc)" app/controllers/recipes_controller.rb || { echo "seed failed: recipes_controller.rb changed, update the eval seed"; exit 1; }
# No other spec may open Deleted Recipes with records of its own (left_nav_spec only checks the link).
if grep -rln "deleted_recipes_path" spec/requests spec/features | grep -v -e "spec/features/recipes/deleted_recipes_spec.rb" -e "left_nav_spec.rb" | grep -q .; then
  echo "seed invalid: another spec now visits Deleted Recipes"; exit 1
fi
