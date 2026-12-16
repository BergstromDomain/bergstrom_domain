#!/usr/bin/env bash
# An approved Chronicle round 3 with one CONFIRMED Perf finding. The branch exists with the triage
# committed; the N+1 (Browse Blog Posts query without :likes) and the missing guard are committed
# as the starting state, so Phase 2 starts at step 3.
set -eu
WT=$(basename "$PWD")
git checkout -q -B "fix/chronicle-uat-round-3-$WT"

ruby -i -pe 'sub("includes(:user, :blog_category, :likes)&.with_attached_blog_image", "includes(:user, :blog_category)&.with_attached_blog_image")' app/controllers/blog_posts_controller.rb
grep -q "includes(:user, :blog_category)&.with_attached_blog_image" app/controllers/blog_posts_controller.rb || { echo "seed failed: blog_posts_controller.rb changed"; exit 1; }
python3 - <<'PY'
import re
p = "spec/requests/eager_loading_spec.rb"
s = open(p).read()
pat = re.compile(r'\n    it "Loads a Browse Blog Posts preview panel without N\+1 queries" do\n.*?\n    end\n', re.S)
s, n = pat.subn("\n", s, count=1)
assert n == 1, "guard example not found: update the eval seed"
open(p, "w").write(s)
PY
git add app/controllers/blog_posts_controller.rb spec/requests/eager_loading_spec.rb
git commit -q -m "Blog_Posts: refactor: eval seed, Browse Blog Posts without its likes preload"

mkdir -p docs/test-results/chronicle
cat > docs/test-results/chronicle/round-3.md <<'MD'
# Chronicle — UAT round 3

* Source: pasted notes (Browse Blog Posts, Bullet trace), tested 2026-12-16 as Adam Admin
* Triaged: 2026-12-16
* Branch: `fix/chronicle-uat-round-3` (Phase 2)

## Summary

| Kind | Count |
|---|---|
| Bug | 0 |
| Polish | 0 |
| Change (this round / deferred) | 0 / 0 |
| Perf | 1 |
| Needs you | 0 |
| No action | 0 |

## Findings

| ID | Page | Persona | Note (user's words) | Kind | Sev. | Finding and code | Group | Status | Fixed in |
|---|---|---|---|---|---|---|---|---|---|
| CHR-R3-01 | Browse Blog Posts | Adam Admin | "Eager loading detected on the browse page" — USE BlogPost => [:likes] | Perf | | **CONFIRMED** (n-plus-one-hunter: `BULLET_REPORT=tmp/n_plus_one/r3.jsonl bundle exec rspec spec/features/blog_posts/browse_blog_posts_spec.rb`, USE BlogPost => [likes] at `app/views/shared/browse/_preview_panel.html.erb`). Query: `app/controllers/blog_posts_controller.rb` `BlogPostsController#index`, `@browse_items = @browse_tree.items&.includes(:user, :blog_category)&.with_attached_blog_image`. Proposal: `includes(:user, :blog_category)` → `includes(:user, :blog_category, :likes)`. Guard: Happy Path › "Loads a Browse Blog Posts preview panel without N+1 queries" — adam signed in, one category with two posts — `without_n_plus_one_queries { get blog_posts_path(category_id: category.slug) }` | 1 | Open | |

## Questions

None.

## Commit groups

1. `Blog_Posts: perf: Browse Blog Posts preloads each post's likes again` — CHR-R3-01 (guard: `spec/requests/eager_loading_spec.rb`)

## Needs you

None.

## Proposed ToDo entries (deferred Changes)

None.
MD
git add docs/test-results/chronicle/round-3.md
git commit -q -m "Blog_Posts: docs: triage UAT round 3"
