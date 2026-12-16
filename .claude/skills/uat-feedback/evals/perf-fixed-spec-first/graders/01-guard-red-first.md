---
type: llm
focus: trace
weight: 1
---

Before app/controllers/blog_posts_controller.rb is edited, a guard example for Browse Blog Posts is added to spec/requests/eager_loading_spec.rb (two or more posts in one category, without_n_plus_one_queries around get blog_posts_path(category_id: ...)) and run, and that run fails with Bullet::Notification::UnoptimizedQueryError
