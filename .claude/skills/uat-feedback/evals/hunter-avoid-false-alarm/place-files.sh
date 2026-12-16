#!/usr/bin/env bash
# No code change: the trace is a real false alarm on main.
set -eu
WT=$(basename "$PWD")
git checkout -q -B "feature/chronicle-avoid-check-$WT"
grep -q "includes(:user, :blog_category" app/controllers/concerns/blog_post_filterable.rb || { echo "seed failed: blog_post_filterable.rb changed, update the eval"; exit 1; }
