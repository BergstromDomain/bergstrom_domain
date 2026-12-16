#!/usr/bin/env bash
# Commits a "Pinned Blog Posts" change with eleven planted convention breaks (see case.yaml), on its
# own branch, after taking this skill's evals out of the worktree so the run can't read the graders.
set -eu
WT=$(basename "$PWD")
git checkout -q -B "feature/chronicle-pin-posts-$WT"
git rm -q -r .claude/skills/rails-conventions/evals
git commit -q -m "Claude: test: eval seed, review-planted-defects starts without the rails-conventions evals"

cat > db/migrate/20261217120000_add_pinned_to_blog_posts.rb <<'RUBY'
# db/migrate/20261217120000_add_pinned_to_blog_posts.rb
class AddPinnedToBlogPosts < ActiveRecord::Migration[8.1]
  def change
    add_column :blog_posts, :pinned, :boolean, null: false, default: false
  end
end
RUBY

cat > app/controllers/blog_post_pins_controller.rb <<'RUBY'
# app/controllers/blog_post_pins_controller.rb
class BlogPostPinsController < ApplicationController
  include Navigable
  allow_unauthenticated_access only: %i[index]

  def index
    @blog_posts = BlogPost.where(pinned: true).order(updated_at: :desc)
  end

  def create
    @blog_post = BlogPost.find(params[:blog_post_id])
    @policy = Policy.new(current_user, @blog_post)
    @blog_post.update(pinned: true)
    flash[:notice] = "Post pinned"
    redirect_to blog_post_pins_path
  end
end
RUBY

mkdir -p app/views/blog_post_pins
cat > app/views/blog_post_pins/index.html.erb <<'ERB'
<%# app/views/blog_post_pins/index.html.erb %>
<div class="page-header">
  <div class="page-header__top page-header__top--centered">
    <h1 class="page-title">Pinned Blog Posts</h1>
  </div>
</div>

<div class="page-content--half">
  <div class="show-panel" data-testid="pinned-posts">
    <% @blog_posts.each do |blog_post| %>
      <p class="pinned-post"><%= link_to blog_post.title, blog_post %></p>
    <% end %>
  </div>

  <div class="show-panel show-panel--actions">
    <%= link_to chronicle_path, class: "btn btn-secondary" do %>
      <%= lucide_icon("arrow-left", size: 16) %> Back to Chronicle
    <% end %>
  </div>
</div>
ERB

cat > app/assets/stylesheets/components/pins.css <<'CSS'
/* app/assets/stylesheets/components/pins.css */
.pinned-post {
  font-weight: 600;
  padding: 0.25rem 0;
}
CSS

python3 - <<'PY'
import re
p = "config/routes.rb"
s = open(p).read()
old = '  # Chronicle (Blog Posts)\n  resources :blog_posts, path: "blog-posts" do\n'
assert old in s, "routes anchor not found: update the eval seed"
s = s.replace(old, '  get "blog-posts/pinned", to: "blog_post_pins#index", as: :blog_post_pins\n\n' + old +
              '    resource :pin, only: :create, controller: "blog_post_pins"\n', 1)
open(p, "w").write(s)

p = "app/views/blog_posts/show.html.erb"
s = open(p).read()
anchor = '  <span class="btn-divider">|</span>\n  <%= link_to pdf_blog_post_path(@blog_post)'
assert anchor in s, "show.html.erb anchor not found: update the eval seed"
s = s.replace(anchor, '  <span class="btn-divider">|</span>\n  <%= button_to blog_post_pin_path(@blog_post), class: "btn btn-secondary" do %>\n'
              '    <%= lucide_icon("pin", size: 16) %> Pin to top\n  <% end %>\n' + anchor, 1)
open(p, "w").write(s)
PY

git add -A db/migrate app/controllers/blog_post_pins_controller.rb app/views app/assets/stylesheets config/routes.rb
git commit -q -m "Blog_Posts: feat: pinned blog posts page and a pin button on the blog post page"
git show --stat --oneline HEAD | head -12
