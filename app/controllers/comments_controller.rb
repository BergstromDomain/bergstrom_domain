# app/controllers/comments_controller.rb
class CommentsController < ApplicationController
  before_action :set_commentable,                only: %i[create]
  before_action :set_comment,                    only: %i[update destroy]
  before_action :require_comment_owner_or_admin!, only: %i[update destroy]
  before_action :refuse_deleting_a_snag_comment!,  only: %i[destroy]

  def create
    unless Policy.new(current_user, @commentable).can_read?
      redirect_to commentable_home_path, alert: "Not authorised."
      return
    end

    # dig, not params[:comment][...]: a request with no comment is a 400 from comment_params below.
    parent = resolve_parent(params.dig(:comment, :parent_id))
    return render_not_found if parent == :not_found
    return redirect_to(@commentable, alert: "The comment you replied to no longer exists.") if parent == :gone

    comment = @commentable.comments.new(comment_params.merge(user: current_user))
    comment.parent = parent

    if comment.save
      redirect_to @commentable
    else
      redirect_to @commentable, alert: comment.errors.full_messages.to_sentence
    end
  end

  def update
    if @comment.update(comment_params)
      redirect_to @comment.commentable
    else
      redirect_to @comment.commentable, alert: @comment.errors.full_messages.to_sentence
    end
  end

  def destroy
    commentable = @comment.commentable
    if @comment.destroy
      redirect_to commentable, notice: "Comment deleted."
    else
      redirect_to commentable, alert: "The comment couldn't be deleted."
    end
  end

  private

  # Nested under whichever commentable route matched: blog_posts/:blog_post_id/comments,
  # recipes/:recipe_id/comments or snag/snags/:snag_id/comments — mirrors LikesController::LIKEABLES.
  COMMENTABLES = { blog_post_id: BlogPost, recipe_id: Recipe, snag_id: Snag }.freeze

  def set_commentable
    key, model = COMMENTABLES.find { |param, _| params.key?(param) }
    @commentable = model == Snag ? find_snag(params[key]) : model.friendly.find(params[key])
  rescue ActiveRecord::RecordNotFound
    render_not_found
  end

  # A Snag has no slug, and someone else's snag isn't found at all, as on its own page
  # (Snag_App.md, Q-P2): a user looks among their own snags, an admin among all of them.
  def find_snag(id)
    (current_user.can_administer? ? Snag.all : current_user.snags).find(id)
  end

  def render_not_found
    render file: "#{Rails.root}/public/404.html", status: :not_found
  end

  def commentable_home_path
    case @commentable
    when Recipe then cookbook_path
    # Not reached today (someone else's snag is a 404 before the Policy check), but kept so a refusal on a
    # snag never lands on Chronicle (Snag #104).
    when Snag   then mine_snag_snags_path
    else chronicle_path
    end
  end

  def set_comment
    @comment = Comment.find(params[:id])
  end

  def require_comment_owner_or_admin!
    # On a snag the author must still be able to open it: a former admin's comment on someone else's
    # snag is a 404 like the snag itself (Snag #101).
    if @comment.commentable.is_a?(Snag) && !Policy.new(current_user, @comment.commentable).can_read?
      return render_not_found
    end
    return if @comment.user_id == current_user.id || current_user.can_administer?
    # Sending them to someone else's snag would tell them it exists (Snag_App.md, Q-P2).
    return render_not_found if @comment.commentable.is_a?(Snag)

    redirect_to @comment.commentable, alert: "Not authorised."
  end

  # Nothing in Snag is deleted, not even a comment: the conversation is the snag's history
  # (Snag_App.md, Q-B7). Its author may still edit it.
  def refuse_deleting_a_snag_comment!
    return unless @comment.commentable.is_a?(Snag)

    redirect_to @comment.commentable, alert: "Comments on a snag are kept as its history and can't be deleted."
  end

  # A reply to a reply flattens onto the same thread rather than nesting
  # further — comments are only ever 2 levels deep (see Comment's own
  # parent_must_be_top_level validation for the defense-in-depth backstop).
  # The parent must be on the same record: a forged parent_id from another
  # post, recipe or snag gives :not_found and a 404; one deleted while the
  # reply was being written gives :gone, and the user is told.
  def resolve_parent(parent_id)
    return nil if parent_id.blank?
    target = @commentable.comments.find_by(id: parent_id)
    return (Comment.exists?(parent_id) ? :not_found : :gone) unless target

    target.parent_id ? target.parent : target
  end

  def comment_params
    params.require(:comment).permit(:body)
  end
end
