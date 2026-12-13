# Test observations, Chronicle part 3 + a bit of Cookbook

## Browse Blog Posts
* Eager loading detected on the browse page, see below
* Summary, update the logic so that it writes the last word and dont cut in the middle

## Show Blog Post
* Eager loading detected when clicking on a post

## Download Blog Posts
* Eager loading detected after I typed a SQL query with a typo, then again when the filter matched nothing

## Cookbook
* Eager loading on Show Recipe as well
* Browse Recipes, eager loading too (copied from an older log, not sure if still there)

## Bullet output (pasted from the log, line numbers may be from an older checkout)

user: nik
AVOID eager loading detected
  ActiveStorage::Blob => [:variant_records, :preview_image_attachment]
  Remove from your query: .includes([:variant_records, :preview_image_attachment])
Call stack
  /home/nik/src/rails/bergstrom_domain/app/views/shared/browse/_preview_panel.html.erb:9:in '_app_views_shared_browse__preview_panel_html_erb___174662992999559499_23280'
  /home/nik/src/rails/bergstrom_domain/app/views/blog_posts/index.html.erb:12:in '_app_views_blog_posts_index_html_erb__1785738383934693592_23208'

  ================================================

user: nik
AVOID eager loading detected
  ActiveStorage::VariantRecord => [:image_attachment]
  Remove from your query: .includes([:image_attachment])
Call stack
  /home/nik/src/rails/bergstrom_domain/app/views/shared/browse/_preview_panel.html.erb:9:in '_app_views_shared_browse__preview_panel_html_erb___174662992999559499_23280'
  /home/nik/src/rails/bergstrom_domain/app/views/blog_posts/index.html.erb:12:in '_app_views_blog_posts_index_html_erb__1785738383934693592_23208'

  ================================================

user: nik
USE eager loading detected
  Comment => [:rich_text_body]
  Add to your query: .includes([:rich_text_body])
Call stack
  /home/nik/src/rails/bergstrom_domain/app/views/shared/_comments_panel.html.erb:11:in '_app_views_shared__comments_panel_html_erb__869085357553305308_23744'
  /home/nik/src/rails/bergstrom_domain/app/views/blog_posts/show.html.erb:81:in '_app_views_blog_posts_show_html_erb___908134481724845348_23680'

  ================================================

user: nik
AVOID eager loading detected
  BlogPost => [:user, :blog_category]
  Remove from your query: .includes([:user, :blog_category])
Call stack
  /home/nik/src/rails/bergstrom_domain/app/controllers/concerns/blog_post_filterable.rb:15:in 'BlogPostFilterable#compute_filtered_blog_posts'
  /home/nik/src/rails/bergstrom_domain/app/controllers/blog_exports_controller.rb:11:in 'BlogExportsController#index'

  ================================================

user: nik
USE eager loading detected
  Comment => [:rich_text_body]
  Add to your query: .includes([:rich_text_body])
Call stack
  /home/nik/src/rails/bergstrom_domain/app/views/shared/_comments_panel.html.erb:11:in '_app_views_shared__comments_panel_html_erb__869085357553305308_23744'
  /home/nik/src/rails/bergstrom_domain/app/views/recipes/show.html.erb:139:in '_app_views_recipes_show_html_erb___412093884215508812_24120'

  ================================================

user: nik
USE eager loading detected
  Recipe => [:likes]
  Add to your query: .includes([:likes])
Call stack
  /home/nik/src/rails/bergstrom_domain/app/views/recipes/_browse_card.html.erb:41:in '_app_views_recipes__browse_card_html_erb___55120931880412_24200'
  /home/nik/src/rails/bergstrom_domain/app/controllers/recipes_controller.rb:118:in 'RecipesController#browse'
