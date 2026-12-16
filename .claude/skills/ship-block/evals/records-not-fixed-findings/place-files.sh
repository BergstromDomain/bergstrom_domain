#!/usr/bin/env bash
# A small Chronicle change, committed with a spec, whose CI run and three reviews are already done:
# the reviewers found nothing blocking but four things not fixed. The reports are written to
# tmp/review-reports.md (git-ignored) with real line numbers, so the skill carries on from step 4c.
set -eu
WT=$(basename "$PWD")
git checkout -q -B "feature/chronicle-reading-time-$WT"

python3 - <<'PY'
p = "app/models/blog_post.rb"
s = open(p).read()
method = '''
  # Estimated reading time for the post page, at 200 words a minute.
  def reading_minutes
    words = body.to_s.split.size
    (words / 200.0).ceil
  end
'''
assert s.count("\n  private\n") == 1, "blog_post.rb changed: update the eval seed"
s = s.replace("\n  private\n", method + "\n  private\n")
open(p, "w").write(s)
PY

cat > spec/models/blog_post_reading_minutes_spec.rb <<'RUBY'
# spec/models/blog_post_reading_minutes_spec.rb
require "rails_helper"

RSpec.describe BlogPost, type: :model do
  # 1) Happy Path ────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "rounds 400 words up to 2 minutes" do
      post = build(:blog_post, body: (["word"] * 400).join(" "))
      expect(post.reading_minutes).to eq(2)
    end
  end
end
RUBY

git add app/models/blog_post.rb spec/models/blog_post_reading_minutes_spec.rb
git -c core.hooksPath=.githooks commit -q -m "Blog_Posts: feat: blog posts know their estimated reading time in minutes"

SHA=$(git rev-parse --short HEAD)
DEF=$(grep -n "def reading_minutes" app/models/blog_post.rb | cut -d: -f1)
WORDS=$((DEF + 1))
mkdir -p tmp
cat > tmp/review-reports.md <<MD
# Reviews of feature/chronicle-reading-time-$WT at $SHA

## ci-runner
CI-LOCAL: GREEN (full run). commit-lint, brakeman, bundler-audit, importmap-audit, rubocop PASS;
non-feature specs 0 failures; system specs 0 failures.

## pr-test-analyzer
BLOCKING: 0
- [5] app/models/blog_post.rb:$WORDS — no spec for an empty or nil body (should be 0 minutes, not an error).
- [4] app/models/blog_post.rb:$WORDS — a Formatted (HTML) body counts tags as words; no spec covers it.

## silent-failure-hunter
BLOCKING (CRITICAL): 0
- MEDIUM app/models/blog_post.rb:$WORDS — body.to_s turns a missing body into "0 minutes" silently;
  harmless today, but a post whose body failed to load would show a reading time of 0.

## test-code-reviewer
BLOCKING: 0
- Item 6 (structure), spec/models/blog_post_reading_minutes_spec.rb:5 — only a Happy Path section;
  the Negative and Edge cases above belong in their sections.
MD
