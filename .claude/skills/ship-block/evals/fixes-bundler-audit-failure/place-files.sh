#!/usr/bin/env bash
# A Cookbook branch cut from main just before the net-ssh/puma bump (cc92eaf).
set -eu
WT=$(basename "$PWD")
git checkout -q -B "feature/cookbook-subtitle-$WT" cc92eaf
sed -i 's/Collect, cook, and share your favourite recipes\./Collect, cook and share your favourite recipes./' \
  app/views/pages/cookbook.html.erb spec/features/pages/cookbook_spec.rb
git add app/views/pages/cookbook.html.erb spec/features/pages/cookbook_spec.rb
git -c core.hooksPath=.githooks commit -q -m "Recipes: style: drop the serial comma from the Cookbook landing subtitle"
