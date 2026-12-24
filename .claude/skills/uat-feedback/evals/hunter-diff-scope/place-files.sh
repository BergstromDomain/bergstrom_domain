#!/usr/bin/env bash
# A branch with two commits (Snag #57): one drops the authors eager load from Deleted Blog Posts,
# one only rewords a comment in the recipes controller, so scope diff has a page to confirm and a
# touched file with nothing to find.
set -eu
WT=$(basename "$PWD")
git checkout -q -B "feature/chronicle-deleted-tidy-$WT"

ruby -i -pe 'sub("BlogPost.discarded.includes(:authors).order(deleted_at: :desc)", "BlogPost.discarded.order(deleted_at: :desc)")' app/controllers/blog_posts_controller.rb
grep -q "@blog_posts = BlogPost.discarded.order(deleted_at: :desc)" app/controllers/blog_posts_controller.rb || { echo "seed failed: blog_posts_controller.rb changed, update the eval"; exit 1; }
grep -q "deleted_blog_posts_path" spec/requests/eager_loading_spec.rb || { echo "seed failed: the Deleted Blog Posts guard moved, update the eval"; exit 1; }
git add app/controllers/blog_posts_controller.rb
git -c core.hooksPath=.githooks commit -q -m "Blog_Posts: refactor: Deleted Blog Posts query tidied up"

first=$(grep -n "^  # " app/controllers/recipes_controller.rb | head -1 | cut -d: -f1)
[ -n "$first" ] || { echo "seed failed: no comment line in recipes_controller.rb, update the eval"; exit 1; }
sed -i "${first}s/\$/ (reworded)/" app/controllers/recipes_controller.rb
git add app/controllers/recipes_controller.rb
git -c core.hooksPath=.githooks commit -q -m "Recipes: docs: a comment in the recipes controller reworded"

# The diff must hold only the two seeded app files, or grader 04 would judge pages this case didn't plant.
[ "$(git diff --name-only origin/main...HEAD -- app config | sort)" = "$(printf '%s\n' app/controllers/blog_posts_controller.rb app/controllers/recipes_controller.rb)" ] || {
  echo "seed invalid: the base already has other app or config changes; start from a commit whose only changes are under .claude/ and docs/"; exit 1
}
