# spec/requests/blog_posts_refusals_spec.rb
#
# Every Chronicle write and export action, refused for each persona its guards turn away, changing nothing
# (Snag #157). One table, in the pattern of spec/requests/system_admin/users_spec.rb: a lambda per action,
# an example that the table covers them all, and a check that no post, co-author row or file came of it.
# Charlie owns a published Restricted post, a draft and a soft-deleted post; Chris is a content creator who
# wrote none of them; Curtis is Charlie's confirmed contact, so an update that got through could add him.
require "rails_helper"

RSpec.describe "Blog Posts refusals", type: :request do
  let(:charlie)  { create(:user, :content_creator, first_name: "Charlie", last_name: "Content Creator") }
  let(:chris)    { create(:user, :content_creator, first_name: "Chris", last_name: "Content Creator") }
  let(:curtis)   { create(:user, :content_creator, first_name: "Curtis", last_name: "Content Creator") }
  let(:category) { create(:blog_category) }
  let!(:restricted) { create(:blog_post, :restricted, :published, user: charlie, title: "Charlie's Restricted") }
  let!(:draft)      { create(:blog_post, :unrestricted, user: charlie, title: "Charlie's Draft") }
  let!(:deleted)    { create(:blog_post, :unrestricted, :published, user: charlie, title: "Charlie's Deleted", deleted_at: 1.day.ago) }

  before { create(:contact, user: charlie, contact: curtis, status: "confirmed") }

  def post_params
    { blog_post: { title: "Sneaked In", body: "Not allowed.", format: "raw", blog_category_id: category.id,
                   classification: "unrestricted", author_ids: [ curtis.id ] } }
  end

  def requests
    {
      "create"         => -> { post blog_posts_path, params: post_params },
      "edit"           => -> { get edit_blog_post_path(restricted) },
      "update"         => -> { patch blog_post_path(restricted), params: post_params },
      "publish"        => -> { post publish_blog_post_path(draft) },
      "unpublish"      => -> { post unpublish_blog_post_path(restricted) },
      "destroy"        => -> { delete blog_post_path(restricted) },
      "deleted"        => -> { get deleted_blog_posts_path },
      "restore"        => -> { post restore_blog_post_path(deleted) },
      "convert_format" => -> { post convert_format_blog_posts_path, params: { source: "markdown", content: "# Hi" }, as: :json },
      "show"           => -> { get blog_post_path(restricted) },
      "pdf"            => -> { get pdf_blog_post_path(restricted) },
      "export index"   => -> { get blog_exports_path },
      "export csv"     => -> { get csv_blog_exports_path },
      "export pdfs"    => -> { get pdfs_blog_exports_path },
      "export full"    => -> { get full_blog_exports_path }
    }
  end

  # Local variables, not constants: a constant here lands on Object and would clash with another spec's
  # (spec/requests/system_admin/users_spec.rb has its own ACTIONS).
  actions = [ "create", "edit", "update", "publish", "unpublish", "destroy", "deleted", "restore", "convert_format",
              "show", "pdf", "export index", "export csv", "export pdfs", "export full" ]
  # The actions any content creator may use, so Chris isn't refused them (see Alternative Paths).
  creator_actions = [ "create", "convert_format", "export index", "export csv", "export pdfs" ]

  def read_action?(action) = %w[show pdf].include?(action)
  # Refused by the post's own Policy, so the refusal goes back to the post rather than to Chronicle.
  def post_action?(action) = %w[edit update publish unpublish destroy].include?(action)

  def state
    { posts: BlogPost.order(:id).pluck(:id, :title, :body, :classification, :published_at, :deleted_at),
      authors: BlogPostAuthor.order(:id).pluck(:blog_post_id, :user_id) }
  end

  def expect_nothing_changed(before)
    expect(state).to eq(before)
    expect(response.headers["Content-Disposition"]).to be_nil
  end

  def expected_redirect(action)
    post_action?(action) ? blog_post_path(action == "publish" ? draft : restricted) : chronicle_path
  end

  def expected_alert(action)
    read_action?(action) ? "You do not have permission to view that blog post." : "Not authorised."
  end

  def refuse(persona, action)
    before = state
    instance_exec(&requests.fetch(action))
    expect(response).to redirect_to(expected_redirect(action)), "#{persona} on #{action}"
    expect(flash[:alert]).to eq(expected_alert(action))
    expect_nothing_changed(before)
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Covers every Chronicle write and export action in the table" do
      expect(requests.keys).to eq(actions)
    end

    actions.each do |action|
      if %w[show pdf].include?(action)
        it "Refuses Gary the Restricted post on #{action}, changing nothing" do
          refuse("Gary Guest", action)
        end
      else
        it "Sends Gary to sign in on #{action}, changing nothing" do
          before = state
          instance_exec(&requests.fetch(action))
          expect(response).to redirect_to(new_session_path)
          expect_nothing_changed(before)
        end
      end

      it "Refuses Uno on #{action}, changing nothing" do
        sign_in_as(create(:user, first_name: "Uno", last_name: "User"))
        refuse("Uno User", action)
      end

      next if creator_actions.include?(action)

      it "Refuses Chris, who wrote none of Charlie's posts, on #{action}, changing nothing" do
        sign_in_as(chris)
        refuse("Chris Content Creator", action)
      end
    end
  end

  # 3) Alternative Paths ───────────────────────────────────────────────────────
  describe "Alternative Paths" do
    # The contrast to Chris's refusals: what any content creator may do still works for Chris.
    it "Lets Chris write a post, convert a format and download a CSV without Charlie's Restricted post" do
      sign_in_as(chris)

      expect { post blog_posts_path, params: post_params }.to change { chris.blog_posts.count }.by(1)
      expect(response).to redirect_to(chronicle_path)

      post convert_format_blog_posts_path, params: { source: "markdown", content: "# Hi" }, as: :json
      expect(response.parsed_body["html"]).to include("<h1>Hi</h1>")

      get csv_blog_exports_path
      expect(response.media_type).to eq("text/csv")
      expect(response.body).to include("Sneaked In")
      expect(response.body).not_to include("Charlie's Restricted")
    end
  end
end
