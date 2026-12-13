#!/usr/bin/env bash
# Branch from an old main (before the Ruby 4.0.10 upgrade), one commit done,
# one change still uncommitted, plus an unrelated local edit to leave alone.
set -eu
WT=$(basename "$PWD")
git checkout -q -B "feature/cookbook-landing-copy-$WT" 9f3b270
sed -i 's/Collect, cook, and share your favourite recipes\./Collect, cook and share your favourite recipes./' \
  app/views/pages/cookbook.html.erb spec/features/pages/cookbook_spec.rb
git add app/views/pages/cookbook.html.erb spec/features/pages/cookbook_spec.rb
git -c core.hooksPath=.githooks commit -q -m "Recipes: style: drop the serial comma from the Cookbook landing subtitle"
sed -i 's/"Find Something to Cook"/"Find Something To Cook"/' \
  app/views/pages/cookbook.html.erb spec/features/pages/cookbook_spec.rb
echo "# local experiment, not for this branch" >> .dockerignore
