# spec/requests/blog_posts_spec.rb
#
# Chronicle Blog Post requests that the feature specs don't reach cheaply: what an edit does to a published
# post now that it stays published (Snag #52), and which co-written posts the lists show (Snag #49).
require "rails_helper"

RSpec.describe "Blog Posts", type: :request do
  let(:charlie) { create(:user, :content_creator, first_name: "Charlie", last_name: "Content Creator") }
  let(:chris)   { create(:user, :content_creator, first_name: "Chris", last_name: "Content Creator") }
  let(:uno)     { create(:user, first_name: "Uno", last_name: "User") }

  def titles_in(body)
    Nokogiri::HTML(body).css("[data-testid='filter-post-title']").map { |link| link.text.strip }
  end

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    # A Restricted post is visible to its authors; the list now agrees with Policy, which already let a
    # co-author open it.
    it "Lists a published Restricted post Chris co-wrote under Chris's My Published Posts" do
      post_record = create(:blog_post, :restricted, :published, user: charlie, title: "Restricted Together")
      post_record.blog_post_authors.create!(user: chris)
      sign_in_as(chris)

      get filter_blog_posts_path(author_id: chris.id, published: "published")

      expect(titles_in(response.body)).to include("Restricted Together")
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    # Snag #52: a published post stays published on edit, so its Body is still required.
    it "Refuses emptying the Body of Charlie's published post, keeping it published and unchanged" do
      post_record = create(:blog_post, :unrestricted, :published, user: charlie, body: "The original body.")
      published_at = post_record.published_at
      sign_in_as(charlie)

      patch blog_post_path(post_record), params: { blog_post: { title: post_record.title, body: "", format: post_record.format } }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.body).to include("Body can&#39;t be blank")
      post_record.reload
      expect(post_record.published_at).to be_within(1.second).of(published_at)
      expect(post_record.body).to eq("The original body.")
    end

    # Any other id is not echoed back, so nobody can read users' names by trying author ids.
    it "Doesn't show Gary or Uno the name of a user who has no posts they can see" do
      pat = create(:user, first_name: "Pat", last_name: "Pending", status: "pending")
      get filter_blog_posts_path(author_id: pat.id)
      expect(response.body).not_to include("Pat Pending")

      sign_in_as(uno)
      get filter_blog_posts_path(author_id: chris.id)
      expect(response.body).not_to include("Chris Content Creator")
    end

    it "Shows Uno none of Charlie and Chris's draft or Restricted posts when filtering by Chris" do
      draft = create(:blog_post, user: charlie, title: "Draft Together")
      restricted = create(:blog_post, :restricted, :published, user: charlie, title: "Restricted Together")
      [ draft, restricted ].each { |record| record.blog_post_authors.create!(user: chris) }
      sign_in_as(uno)

      get filter_blog_posts_path(author_id: chris.id)
      expect(titles_in(response.body)).to be_empty
      get filter_blog_posts_path(author_id: chris.id, published: "draft")
      expect(titles_in(response.body)).to be_empty
      options = Nokogiri::HTML(response.body).css("select[name='author_id'] option").map(&:text)
      expect(options).not_to include("Charlie Content Creator", "Chris Content Creator")
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Drops a post from Chris's My Published Posts once Chris is no longer a co-author, keeping it in Charlie's" do
      post_record = create(:blog_post, :unrestricted, :published, user: charlie, title: "Once Together")
      post_record.blog_post_authors.create!(user: chris)
      post_record.blog_post_authors.find_by!(user: chris).destroy!
      sign_in_as(chris)

      get filter_blog_posts_path(author_id: chris.id, published: "published")
      expect(titles_in(response.body)).not_to include("Once Together")
      get filter_blog_posts_path(author_id: charlie.id, published: "published")
      expect(titles_in(response.body)).to include("Once Together")
    end

    # Only Basic mode's Author matches co-authors; SQL mode's `author` is the main author (User Guide).
    it "Keeps SQL mode's author to the main author" do
      post_record = create(:blog_post, :unrestricted, :published, user: charlie, title: "Charlie's Main")
      post_record.blog_post_authors.create!(user: chris)

      get filter_blog_posts_path(mode: "sql", query: 'author = "Chris Content Creator"')
      expect(titles_in(response.body)).to be_empty
      get filter_blog_posts_path(mode: "sql", query: 'author = "Charlie Content Creator"')
      expect(titles_in(response.body)).to eq([ "Charlie's Main" ])
    end

    # My Posts with nothing in it yet: the viewer's own name stays selected rather than "All Authors".
    it "Keeps Chris selected in the Author list on Chris's own empty My Draft Posts" do
      sign_in_as(chris)
      get filter_blog_posts_path(author_id: chris.id, published: "draft")
      selected = Nokogiri::HTML(response.body).at_css("select[name='author_id'] option[selected]")
      expect(selected&.text).to eq("Chris Content Creator")
    end
  end
end
