# spec/requests/snag_comments_spec.rb
require "rails_helper"

# Snag Block 4: the reporter and the admins talk on a snag (Snag_App.md, TEST DESIGN Block 4). Nobody else
# finds the snag (a 404, as for the snag itself), and nobody deletes a comment on a snag (Q-B7, Option B).
RSpec.describe "Snag comments", type: :request do
  let(:uno)     { create(:user) }
  let(:ulrika)  { create(:user) }
  let(:charlie) { create(:user, :content_creator) }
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

    it "Refuses to let someone else edit the reporter's comment" do
      comment = create(:comment, commentable: snag, user: uno, body: "Original words")
      sign_in_as(ulrika)

      patch comment_path(comment), params: comment_params("Changed by Ulrika")

      expect(flash[:alert]).to eq("Not authorised.")
      expect(comment.reload.body.to_plain_text).to eq("Original words")
    end

    context "when deleting a comment on a snag (Q-B7)" do
      let!(:comment) { create(:comment, commentable: snag, user: uno, body: "Keep me") }

      it "Refuses the author" do
        sign_in_as(uno)

        expect { delete comment_path(comment) }.not_to change(Comment, :count)
        expect(response).to redirect_to(snag_snag_path(snag))
        expect(flash[:alert]).to eq("Not authorised.")
      end

      it "Refuses an admin" do
        sign_in_as(adam)

        expect { delete comment_path(comment) }.not_to change(Comment, :count)
        expect(response).to redirect_to(snag_snag_path(snag))
        expect(flash[:alert]).to eq("Not authorised.")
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

    it "Lets the reporter comment on their own closed snag" do
      snag.update!(status: :done)
      sign_in_as(uno)

      expect { post snag_snag_comments_path(snag), params: comment_params("It's back again.") }
        .to change(snag.comments, :count).by(1)
    end

    it "Still lets a Chronicle reader delete their own comment (Q-B7 is for Snag only)" do
      comment = create(:comment, user: charlie)
      sign_in_as(charlie)

      expect { delete comment_path(comment) }.to change(Comment, :count).by(-1)
    end
  end
end
