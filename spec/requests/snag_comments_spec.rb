# spec/requests/snag_comments_spec.rb
require "rails_helper"

# Snag Block 4: the reporter and the admins talk on a snag (Snag_App.md, TEST DESIGN Block 4). Nobody else
# finds the snag (a 404, as for the snag itself), and nobody deletes a comment on a snag (Q-B7, Option B).
RSpec.describe "Snag comments", type: :request do
  let(:uno)     { create(:user) }
  let(:ulrika)  { create(:user) }
  let(:charlie) { create(:user, :content_creator) }
  let(:chris)   { create(:user, :content_creator, first_name: "Chris", last_name: "Content Creator") }
  let(:adam)    { create(:user, :admin) }
  let(:sam)     { create(:user, :system_admin) }
  let(:snag)    { create(:snag, user: uno) }

  def comment_params(body, parent_id: nil)
    { comment: { body: body, parent_id: parent_id }.compact }
  end

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Saves Adam's reply to the reporter's comment and goes back to the snag" do
      unos = create(:comment, commentable: snag, user: uno, body: "It still happens on my phone.")
      sign_in_as(adam)

      expect { post snag_snag_comments_path(snag), params: comment_params("Which phone?", parent_id: unos.id) }
        .to change(Comment, :count).by(1)

      reply = Comment.last
      expect(response).to redirect_to(snag_snag_path(snag))
      expect(reply).to have_attributes(commentable: snag, user: adam, parent: unos)
      expect(reply.body.to_plain_text).to eq("Which phone?")
    end

    it "Lets Sam comment on any snag" do
      sign_in_as(sam)

      expect { post snag_snag_comments_path(snag), params: comment_params("Looking at it now.") }
        .to change(snag.comments, :count).by(1)
      expect(response).to redirect_to(snag_snag_path(snag))
      expect(snag.comments.last.user).to eq(sam)
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Sends Gary to sign in when he posts a comment" do
      expect { post snag_snag_comments_path(snag), params: comment_params("Hello") }.not_to change(Comment, :count)
      expect(response).to redirect_to(new_session_path)
    end

    it "Doesn't find someone else's snag when an app user comments on it" do
      sign_in_as(ulrika)

      expect { post snag_snag_comments_path(snag), params: comment_params("Me too") }.not_to change(Comment, :count)
      expect(response).to have_http_status(:not_found)
    end

    it "Doesn't find someone else's snag when a content creator comments on it" do
      sign_in_as(charlie)

      expect { post snag_snag_comments_path(snag), params: comment_params("Me too") }.not_to change(Comment, :count)
      expect(response).to have_http_status(:not_found)
    end

    it "Refuses an empty comment and says why" do
      sign_in_as(uno)

      expect { post snag_snag_comments_path(snag), params: comment_params("") }.not_to change(Comment, :count)
      expect(response).to redirect_to(snag_snag_path(snag))
      expect(flash[:alert]).to eq("Body can't be blank")
    end

    it "Doesn't find the reporter's comment when someone else edits it" do
      comment = create(:comment, commentable: snag, user: uno, body: "Original words")
      sign_in_as(ulrika)

      patch comment_path(comment), params: comment_params("Changed by Ulrika")

      expect(response).to have_http_status(:not_found)
      expect(comment.reload.body.to_plain_text).to eq("Original words")
    end

    it "Doesn't find the reporter's comment when someone else deletes it" do
      comment = create(:comment, commentable: snag, user: uno)
      sign_in_as(ulrika)

      expect { delete comment_path(comment) }.not_to change(Comment, :count)
      expect(response).to have_http_status(:not_found)
    end

    # Snag #101: being the author isn't enough on a snag; the author must still be able to open it.
    it "Doesn't find Ulrika's old comment on Uno's snag when Ulrika edits it after losing the admin role" do
      ulrika.update!(role: :admin)
      comment = create(:comment, commentable: snag, user: ulrika, body: "Written while an admin")
      ulrika.update!(role: :app_user)
      sign_in_as(ulrika)

      patch comment_path(comment), params: comment_params("Changed after the role went")

      expect(response).to have_http_status(:not_found)
      expect(comment.reload.body.to_plain_text).to eq("Written while an admin")
    end

    # The read check runs before the "kept as its history" refusal, whose redirect would show the snag exists.
    it "Doesn't find Ulrika's old comment on Uno's snag when Ulrika deletes it after losing the admin role" do
      ulrika.update!(role: :admin)
      comment = create(:comment, commentable: snag, user: ulrika, body: "Written while an admin")
      ulrika.update!(role: :app_user)
      sign_in_as(ulrika)

      expect { delete comment_path(comment) }.not_to change(Comment, :count)
      expect(response).to have_http_status(:not_found)
      expect(flash[:alert]).to be_nil
    end

    # Snag #102: the refused cases that had no spec on Chronicle and Cookbook comments.
    it "Refuses Uno a comment on a Blog Post Uno can't read" do
      blog_post = create(:blog_post, :restricted, :published, user: charlie)
      sign_in_as(uno)

      expect { post blog_post_comments_path(blog_post), params: comment_params("Can I see this?") }.not_to change(Comment, :count)
      expect(response).to redirect_to(chronicle_path)
      expect(flash[:alert]).to eq("Not authorised.")
    end

    it "Refuses Chris a comment on a Recipe Chris can't read" do
      recipe = create(:recipe, :restricted, :published, user: charlie)
      sign_in_as(chris)

      expect { post recipe_comments_path(recipe), params: comment_params("Looks tasty") }.not_to change(Comment, :count)
      expect(response).to redirect_to(cookbook_path)
      expect(flash[:alert]).to eq("Not authorised.")
    end

    # On a post Uno can read, so the only reason for the refusal is that Uno isn't the author.
    it "Refuses Uno deleting someone else's Blog Post comment" do
      comment = create(:comment, user: charlie, commentable: create(:blog_post, :unrestricted, :published, user: charlie))
      sign_in_as(uno)

      expect { delete comment_path(comment) }.not_to change(Comment, :count)
      expect(response).to redirect_to(blog_post_path(comment.commentable))
      expect(flash[:alert]).to eq("Not authorised.")
    end

    # Snag #186: more refused cases.
    it "Refuses Uno editing someone else's Blog Post comment" do
      comment = create(:comment, user: charlie, body: "Charlie's words",
                                 commentable: create(:blog_post, :unrestricted, :published, user: charlie))
      sign_in_as(uno)

      patch comment_path(comment), params: comment_params("Uno's words")

      expect(response).to redirect_to(blog_post_path(comment.commentable))
      expect(flash[:alert]).to eq("Not authorised.")
      expect(comment.reload.body.to_plain_text).to eq("Charlie's words")
    end

    it "Doesn't find a comment on Uno's snag when Chris, not the reporter, edits or deletes it" do
      comment = create(:comment, commentable: snag, user: uno, body: "Original words")
      sign_in_as(chris)

      patch comment_path(comment), params: comment_params("Changed by Chris")
      expect(response).to have_http_status(:not_found)
      expect { delete comment_path(comment) }.not_to change(Comment, :count)
      expect(response).to have_http_status(:not_found)
      expect(comment.reload.body.to_plain_text).to eq("Original words")
    end

    it "Doesn't find Adam's comment when Uno edits it on Uno's own snag" do
      comment = create(:comment, commentable: snag, user: adam, body: "Which phone?")
      sign_in_as(uno)

      patch comment_path(comment), params: comment_params("Changed by Uno")

      expect(response).to have_http_status(:not_found)
      expect(comment.reload.body.to_plain_text).to eq("Which phone?")
    end

    it "Sends Gary to sign in when he edits or deletes a comment" do
      comment = create(:comment, commentable: snag, user: uno, body: "Original words")

      patch comment_path(comment), params: comment_params("Changed by Gary")
      expect(response).to redirect_to(new_session_path)
      expect { delete comment_path(comment) }.not_to change(Comment, :count)
      expect(response).to redirect_to(new_session_path)
      expect(comment.reload.body.to_plain_text).to eq("Original words")
    end

    context "when deleting a comment on a snag (Q-B7)" do
      let!(:comment) { create(:comment, commentable: snag, user: uno, body: "Keep me") }

      it "Refuses the author" do
        sign_in_as(uno)

        expect { delete comment_path(comment) }.not_to change(Comment, :count)
        expect(response).to redirect_to(snag_snag_path(snag))
        expect(flash[:alert]).to eq("Comments on a snag are kept as its history and can't be deleted.")
      end

      it "Refuses an admin" do
        sign_in_as(adam)

        expect { delete comment_path(comment) }.not_to change(Comment, :count)
        expect(response).to redirect_to(snag_snag_path(snag))
        expect(flash[:alert]).to eq("Comments on a snag are kept as its history and can't be deleted.")
      end

      # Snag #186: a System Admin is refused too (the matrix says no one deletes).
      it "Refuses Sam" do
        sign_in_as(sam)

        expect { delete comment_path(comment) }.not_to change(Comment, :count)
        expect(response).to redirect_to(snag_snag_path(snag))
        expect(flash[:alert]).to eq("Comments on a snag are kept as its history and can't be deleted.")
      end
    end

    it "Doesn't hang a reply off a comment on another snag" do
      sams_snag = create(:snag, user: sam)
      sams_comment = create(:comment, commentable: sams_snag, user: sam, body: "Sam's own note")
      sign_in_as(uno)

      expect { post snag_snag_comments_path(snag), params: comment_params("Sneaky", parent_id: sams_comment.id) }
        .not_to change(Comment, :count)
      expect(response).to have_http_status(:not_found)
    end

    it "Doesn't hang a reply on a Blog Post off a comment on another Blog Post" do
      other_posts_comment = create(:comment, user: adam)
      blog_post = create(:blog_post, user: charlie)
      sign_in_as(charlie)

      expect { post blog_post_comments_path(blog_post), params: comment_params("Sneaky", parent_id: other_posts_comment.id) }
        .not_to change(Comment, :count)
      expect(response).to have_http_status(:not_found)
    end

    it "Doesn't hang a reply on a snag off a comment on a Recipe" do
      recipe_comment = create(:comment, commentable: create(:recipe), user: uno)
      sign_in_as(uno)

      expect { post snag_snag_comments_path(snag), params: comment_params("Sneaky", parent_id: recipe_comment.id) }
        .not_to change(Comment, :count)
      expect(response).to have_http_status(:not_found)
    end
  end

  # 3) Alternative Paths ──────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Lets the reporter edit their own comment" do
      comment = create(:comment, commentable: snag, user: uno, body: "Typo in here")
      sign_in_as(uno)

      patch comment_path(comment), params: comment_params("No typo now")

      expect(response).to redirect_to(snag_snag_path(snag))
      expect(comment.reload.body.to_plain_text).to eq("No typo now")
    end

    it "Lets Adam edit Adam's own comment on Uno's snag" do
      comment = create(:comment, commentable: snag, user: adam, body: "Lookin at it")
      sign_in_as(adam)

      patch comment_path(comment), params: comment_params("Looking at it")

      expect(response).to redirect_to(snag_snag_path(snag))
      expect(comment.reload.body.to_plain_text).to eq("Looking at it")
    end

    it "Lets the reporter comment on their own closed snag" do
      snag.update!(status: :done)
      sign_in_as(uno)

      expect { post snag_snag_comments_path(snag), params: comment_params("It's back again.") }
        .to change(snag.comments, :count).by(1)
      expect(response).to redirect_to(snag_snag_path(snag))
      expect(snag.comments.last.user).to eq(uno)
    end

    it "Lets an admin correct the reporter's comment by its URL" do
      comment = create(:comment, commentable: snag, user: uno, body: "Recieved twice")
      sign_in_as(adam)

      patch comment_path(comment), params: comment_params("Received twice")

      expect(response).to redirect_to(snag_snag_path(snag))
      expect(comment.reload.body.to_plain_text).to eq("Received twice")
    end

    it "Still lets a Chronicle reader delete their own comment (Q-B7 is for Snag only)" do
      comment = create(:comment, user: charlie)
      sign_in_as(charlie)

      expect { delete comment_path(comment) }.to change(Comment, :count).by(-1)
      expect(response).to redirect_to(blog_post_path(comment.commentable))
      expect(flash[:notice]).to eq("Comment deleted.")
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    # Snag #103: a delete that fails says so instead of "Comment deleted.".
    # The stub follows set_comment's Comment.find(params[:id]); if that look-up changes, the real delete runs and
    # this fails loudly.
    it "Says the comment couldn't be deleted when the delete fails, and keeps it" do
      comment = create(:comment, user: charlie)
      allow(Comment).to receive(:find).with(comment.id.to_s).and_return(comment)
      allow(comment).to receive(:destroy).and_return(false)
      sign_in_as(charlie)

      expect { delete comment_path(comment) }.not_to change(Comment, :count)
      expect(response).to redirect_to(blog_post_path(comment.commentable))
      expect(flash[:alert]).to eq("The comment couldn't be deleted.")
      expect(flash[:notice]).to be_nil
    end

    it "Doesn't find a snag that doesn't exist, even for an admin" do
      sign_in_as(adam)

      expect { post snag_snag_comments_path(snag_id: 999_999), params: comment_params("Hello") }
        .not_to change(Comment, :count)
      expect(response).to have_http_status(:not_found)
    end

    it "Says so when the comment being replied to was deleted meanwhile" do
      blog_post = create(:blog_post, user: charlie)
      gone_id = create(:comment, commentable: blog_post, user: charlie).tap(&:destroy).id
      sign_in_as(adam)

      expect { post blog_post_comments_path(blog_post), params: comment_params("Agreed!", parent_id: gone_id) }
        .not_to change(Comment, :count)
      expect(response).to redirect_to(blog_post_path(blog_post))
      expect(flash[:alert]).to eq("The comment you replied to no longer exists.")
    end

    it "Answers a comment request with no comment in it as a bad request" do
      sign_in_as(uno)

      expect { post snag_snag_comments_path(snag), params: {} }.not_to change(Comment, :count)
      expect(response).to have_http_status(:bad_request)
    end
  end
end
