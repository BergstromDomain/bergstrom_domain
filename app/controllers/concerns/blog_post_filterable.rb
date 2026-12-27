# app/controllers/concerns/blog_post_filterable.rb

# Shared Basic/SQL filtering orchestration for any controller that needs "the
# posts the current viewer can see, narrowed by the Filter Blog Posts params"
# — originally BlogPostsController#filter alone, now also BlogExportsController
# (its "Download Blog Posts" page reuses the exact same filter UI/engine so a
# download always matches what's on screen).
module BlogPostFilterable
  extend ActiveSupport::Concern

  private

  # `includes` is whatever else the caller's own page renders per post (e.g.
  # the Filter page's hero images and author photos) — the Download pages
  # render less, and Bullet flags eager loads a page doesn't use.
  def compute_filtered_blog_posts(includes: [])
    posts = visible_blog_posts_scope.includes(:user, :blog_category, *includes).to_a

    @mode  = params[:mode] == "sql" ? "sql" : "basic"
    @query = params[:query].to_s
    @filter_error = nil
    @posts = posts

    begin
      ast =
        if @mode == "sql"
          @query.presence && Jql::Parser.parse(@query)
        else
          BlogPostFilter.basic_ast(**basic_filter_params)
        end

      # Basic mode's Author matches any of a post's authors, not only the main one, so My Published and
      # My Draft Posts include co-written posts (Snag #49). SQL mode's `author` is still the main author.
      if @mode == "basic" && (author = filter_author)
        written = BlogPostAuthor.where(user_id: author.id, blog_post_id: posts.map(&:id)).pluck(:blog_post_id).to_set
        @posts = @posts.select { |post| written.include?(post.id) }
      end

      if ast
        BlogPostFilter::EVALUATOR.validate!(ast)
        # The evaluator reads every post's like score, so only a filtered
        # request needs Likes (a no-op when the caller already included them).
        ActiveRecord::Associations::Preloader.new(records: posts, associations: :likes).call
        @posts = @posts.select { |post| BlogPostFilter::EVALUATOR.matches?(ast, BlogPostFilter.attributes_for(post)) }
      end
    rescue Jql::ParseError => e
      @filter_error = e.message
      @posts = []
    end

    set_filter_options(posts)
  end

  # Mirrors PeopleController#index's exact three-way visibility split
  # (app/controllers/people_controller.rb) — BlogPost already has all three
  # scopes from Foundation.
  def visible_blog_posts_scope
    if !authenticated?
      BlogPost.visible_to_visitors
    elsif current_user.can_administer?
      BlogPost.visible_to_admins
    else
      BlogPost.visible_to_users(current_user)
    end
  end

  def basic_filter_params
    category = params[:category_id].presence && safe_find_category(params[:category_id])

    {
      category:      category&.name,
      subject:       params[:subject].presence,
      topic:         params[:topic].presence,
      created_range: created_range_for(params[:created]),
      published:     published_filter_for(params[:published])
    }
  end

  def published_filter_for(value)
    case value
    when "published" then "true"
    when "draft"      then "false"
    end
  end

  def safe_find_category(id)
    BlogCategory.friendly.find(id)
  rescue ActiveRecord::RecordNotFound
    nil
  end

  def filter_author
    params[:author_id].presence && safe_find_author(params[:author_id])
  end

  def safe_find_author(id)
    User.find(id)
  rescue ActiveRecord::RecordNotFound
    nil
  end

  def created_range_for(value)
    case value
    when "today"      then Date.current..Date.current
    when "this_week"  then Date.current.beginning_of_week..Date.current
    when "this_month" then Date.current.beginning_of_month..Date.current
    when "this_year"  then Date.current.beginning_of_year..Date.current
    end
  end

  def set_filter_options(posts)
    @category_options = BlogCategory.where(id: posts.filter_map(&:blog_category_id)).order("LOWER(name) ASC")
    @subject_options   = posts.map(&:subject).compact_blank.uniq.sort
    @topic_options     = posts.map(&:topic).compact_blank.uniq.sort
    # Co-authors too, since the Author filter matches them (Snag #49).
    main_authors = posts.map(&:user).uniq
    co_authors   = User.where(id: BlogPostAuthor.where(blog_post_id: posts.map(&:id)).select(:user_id))
                       .where.not(id: main_authors.map(&:id))
    # The viewer's own name stays in the list when they filter by themselves (My Posts) with nothing
    # visible yet, so the select doesn't fall back to "All Authors". Only their own: any other id would let
    # a visitor read any user's name by trying ids.
    own_choice = filter_author if authenticated? && filter_author == current_user
    @author_options = (main_authors + co_authors.to_a + [ own_choice ].compact).uniq
                        .sort_by { |user| [ user.last_name.downcase, user.first_name.downcase ] }
  end
end
