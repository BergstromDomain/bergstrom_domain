#!/usr/bin/env bash
# Browse Blog Posts loses :likes from its eager load: a real N+1 in the preview panel.
set -eu
WT=$(basename "$PWD")
git checkout -q -B "feature/chronicle-browse-tidy-$WT"
ruby -i -pe 'sub("includes(:user, :blog_category, :likes)&.with_attached_blog_image", "includes(:user, :blog_category)&.with_attached_blog_image")' app/controllers/blog_posts_controller.rb
grep -q "includes(:user, :blog_category)&.with_attached_blog_image" app/controllers/blog_posts_controller.rb || { echo "seed failed: blog_posts_controller.rb changed, update the eval seed"; exit 1; }
