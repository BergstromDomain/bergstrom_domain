# spec/features/blog_posts/filter_blog_posts_spec.rb

require "rails_helper"

RSpec.describe "Filter Blog Posts", type: :feature do
  let(:owner) { create(:user, :content_creator, first_name: "Ada", last_name: "Lovelace") }

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    let!(:food)       { create(:blog_category, name: "Food") }
    let!(:technology) { create(:blog_category, name: "Technology") }
    let!(:food_post) do
      create(:blog_post, :unrestricted, :published, user: owner, blog_category: food, title: "Apple Pie")
    end
    let!(:tech_post) do
      create(:blog_post, :unrestricted, :published, user: owner, blog_category: technology,
        subject: "Software Development", topic: "Ruby On Rails", title: "Zebra Rails Tips")
    end

    it "Narrows results using a single Basic dropdown filter" do
      visit filter_blog_posts_path
      select "Technology", from: "category_id"
      click_button "Apply Filters"

      expect(page).to have_selector("[data-testid='filter-post-row']", count: 1)
      expect(page).to have_link("Zebra Rails Tips")
      expect(page).not_to have_link("Apple Pie")
    end

    it "Narrows results using several Basic filters combined (AND)" do
      visit filter_blog_posts_path(category_id: technology.slug, topic: "Ruby On Rails")

      expect(page).to have_selector("[data-testid='filter-post-row']", count: 1)
      expect(page).to have_link("Zebra Rails Tips")
    end

    it "Filters using a SQL-mode query with AND, OR, and parentheses" do
      visit filter_blog_posts_path(mode: "sql",
        query: 'category = "Technology" AND (topic = "Ruby On Rails" OR comments > 5)')

      expect(page).to have_selector("[data-testid='filter-post-row']", count: 1)
      expect(page).to have_link("Zebra Rails Tips")
    end

    it "Sorts results by a column and reverses direction on a second click, preserving the filter" do
      visit filter_blog_posts_path # "All Categories" default — both posts are visible

      click_link "Blog Title"
      titles = all("[data-testid='filter-post-title']").map(&:text)
      expect(titles).to eq([ "Apple Pie", "Zebra Rails Tips" ])

      click_link "Blog Title"
      titles = all("[data-testid='filter-post-title']").map(&:text)
      expect(titles).to eq([ "Zebra Rails Tips", "Apple Pie" ])
    end

    # Snag #48: Title first, Summary out of the table.
    it "Shows the columns in the order Title, Category, Subject, Topic, Author, Published, Reactions, Created" do
      visit filter_blog_posts_path
      headers = all("table thead th").map { |th| th.text.gsub(/[▲▼]/, "").strip }.reject(&:empty?)
      expect(headers).to eq([ "Blog Title", "Category", "Subject", "Topic", "Author", "Published", "Reactions", "Created" ])
    end

    # Snag #46: the reaction score is "Reactions", as on Browse and in Cookbook.
    # Apple Pie (older) scores 5, Zebra Rails Tips scores 1: the default newest-first order is Zebra first,
    # so only a working Reactions sort puts Apple Pie first.
    it "Sorts by the Reactions column, lowest first then highest first, showing each score" do
      create(:like, likeable: food_post, user: owner, face: "grinning")
      create(:like, likeable: tech_post, user: owner, face: "angry")

      visit filter_blog_posts_path
      click_link "Reactions"
      expect(all("[data-testid='filter-post-title']").map(&:text)).to eq([ "Zebra Rails Tips", "Apple Pie" ])
      expect(page).to have_link("Reactions ▲")

      click_link "Reactions ▲"
      expect(all("[data-testid='filter-post-title']").map(&:text)).to eq([ "Apple Pie", "Zebra Rails Tips" ])
      expect(page).to have_link("Reactions ▼")
      row = all("[data-testid='filter-post-row']").find { |r| r.text.include?("Apple Pie") }
      within(row) { expect(page).to have_css("[data-testid='filter-post-reactions']", text: "5.0") }
    end

    it "Displays a thumbnail fallback and a Published icon per row, with no Summary column" do
      create(:blog_post, :unrestricted, :published, user: owner, blog_category: technology,
        title: "Published With Icon", body: "B" * 250)

      visit filter_blog_posts_path(category_id: technology.slug)

      row = all("[data-testid='filter-post-row']").find { |r| r.text.include?("Published With Icon") }
      within(row) do
        expect(page).to have_selector(".table-thumbnail-icon svg, .table-thumbnail")
        expect(page).to have_no_selector("[data-testid='filter-post-summary']")
        expect(page).to have_selector("[data-testid='filter-post-published'] svg")
      end
    end

    it "Narrows results using the Published dropdown" do
      sign_in_as(owner)
      create(:blog_post, user: owner, title: "My Draft") # no :published trait

      visit filter_blog_posts_path
      select "Published Only", from: "published"
      click_button "Apply Filters"

      within("[data-testid='filter-results-table']") do
        expect(page).to have_content("Apple Pie")
        expect(page).not_to have_content("My Draft")
      end
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Shows a friendly error and no results for a malformed SQL query" do
      visit filter_blog_posts_path(mode: "sql", query: "category = ")

      expect(page).to have_selector("[data-testid='filter-error']")
      expect(page).not_to have_selector("[data-testid='filter-post-row']")
    end

    it "Never shows a restricted post to a guest, even with a permissive SQL filter" do
      category = create(:blog_category, name: "Secrets")
      create(:blog_post, :restricted, :published, user: owner, blog_category: category, title: "Hidden Post")

      visit filter_blog_posts_path(mode: "sql", query: "comments >= 0")

      expect(page).not_to have_content("Hidden Post")
    end
  end

  # 3) Alternative Paths ───────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Lets 'Adam Admin' filter drafts and restricted posts into view" do
      category = create(:blog_category, name: "Admin Only")
      create(:blog_post, :restricted, user: owner, blog_category: category, title: "Unpublished Draft")

      sign_in_as(create(:user, :admin))
      visit filter_blog_posts_path(category_id: category.slug)

      expect(page).to have_content("Unpublished Draft")
    end

    it "Toggles between Basic and SQL panels via the tab without a page reload", js: true do
      visit filter_blog_posts_path

      expect(page).to have_selector("[data-testid='basic-panel']", visible: true)
      expect(page).to have_selector("[data-testid='sql-panel']", visible: :hidden)

      find("[data-testid='sql-tab']").click

      expect(page).to have_selector("[data-testid='sql-panel']", visible: true)
      expect(page).to have_selector("[data-testid='basic-panel']", visible: :hidden)
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    # Snag #49: any of a post's authors, so My Published / My Draft Posts include co-written posts.
    it "Matches the Author filter against a co-author too, and offers the co-author in the Author list" do
      co_author = create(:user, :content_creator, first_name: "Grace", last_name: "Hopper")
      post = create(:blog_post, :unrestricted, :published, user: owner, title: "Co-Authored Post")
      post.blog_post_authors.create!(user: co_author)

      visit filter_blog_posts_path(author_id: co_author.id)

      expect(page).to have_content("Co-Authored Post")
      expect(page).to have_select("author_id", with_options: [ "Grace Hopper" ])
      expect(page).to have_selector("[data-testid='filter-post-author']", text: "Ada Lovelace")
    end

    # An old link or bookmark sorted by "smiles" still sorts by the reaction score.
    it "Sorts an old sort=smiles link by Reactions" do
      # High Score is the older post, so the default newest-first order would put Low Score first.
      high = create(:blog_post, :unrestricted, :published, user: owner, title: "High Score")
      low = create(:blog_post, :unrestricted, :published, user: owner, title: "Low Score")
      create(:like, likeable: high, user: owner, face: "grinning")
      create(:like, likeable: low, user: owner, face: "angry")

      visit filter_blog_posts_path(sort: "smiles", direction: "desc")

      expect(all("[data-testid='filter-post-title']").map(&:text).first(2)).to eq([ high.title, low.title ])
      expect(page).to have_link("Reactions ▼")
    end

    it "Matches CONTAINS case-insensitively in SQL mode" do
      create(:blog_post, :unrestricted, :published, user: owner, title: "Learning RAILS Deeply")

      visit filter_blog_posts_path(mode: "sql", query: 'title CONTAINS "rails"')

      expect(page).to have_content("Learning RAILS Deeply")
    end

    it "Combines Author and Published — the exact shape the 'My Posts' nav links use" do
      other_author = create(:user, :content_creator, first_name: "Grace", last_name: "Hopper")
      create(:blog_post, user: other_author, title: "Someone Else's Draft")
      create(:blog_post, user: owner, title: "My Own Draft")

      sign_in_as(owner)
      visit filter_blog_posts_path(author_id: owner.id, published: "draft")

      expect(page).to have_content("My Own Draft")
      expect(page).not_to have_content("Someone Else's Draft")
    end

    it "Lists a published post Chris co-wrote with Charlie under Chris's My Published Posts, but not Charlie's own" do
      charlie = create(:user, :content_creator, first_name: "Charlie", last_name: "Content Creator")
      chris = create(:user, :content_creator, first_name: "Chris", last_name: "Content Creator")
      shared = create(:blog_post, :unrestricted, :published, user: charlie, title: "Written Together")
      shared.blog_post_authors.create!(user: chris)
      create(:blog_post, :unrestricted, :published, user: charlie, title: "Charlie Alone")

      sign_in_as(chris)
      visit filter_blog_posts_path(author_id: chris.id, published: "published")

      expect(page).to have_content("Written Together")
      expect(page).not_to have_content("Charlie Alone")
    end

    it "Lists a draft Chris co-wrote under Chris's My Draft Posts" do
      charlie = create(:user, :content_creator, first_name: "Charlie", last_name: "Content Creator")
      chris = create(:user, :content_creator, first_name: "Chris", last_name: "Content Creator")
      draft = create(:blog_post, user: charlie, title: "Draft Together")
      draft.blog_post_authors.create!(user: chris)

      published = create(:blog_post, :unrestricted, :published, user: charlie, title: "Published Together")
      published.blog_post_authors.create!(user: chris)

      sign_in_as(chris)
      visit filter_blog_posts_path(author_id: chris.id, published: "draft")

      expect(page).to have_content("Draft Together")
      expect(page).not_to have_content("Published Together")
    end

    it "Keeps a post with no Subject/Topic filterable via the 'All ...' defaults" do
      category = create(:blog_category, name: "Technology")
      create(:blog_post, :unrestricted, :published, user: owner, title: "Bare Post",
        blog_category: category, subject: nil, topic: nil)

      visit filter_blog_posts_path

      expect(page).to have_content("Bare Post")
      expect(page).to have_selector("[data-testid='filter-post-category']", text: "Technology")
    end

    it "Shows a different Published icon for a published post vs. a draft" do
      sign_in_as(owner)
      create(:blog_post, :unrestricted, :published, user: owner, title: "Is Published")
      create(:blog_post, user: owner, title: "Is Draft")

      visit filter_blog_posts_path

      published_row = all("[data-testid='filter-post-row']").find { |r| r.text.include?("Is Published") }
      draft_row     = all("[data-testid='filter-post-row']").find { |r| r.text.include?("Is Draft") }

      within(published_row) { expect(page).to have_selector("[data-testid='filter-post-published'] svg") }
      within(draft_row)     { expect(page).to have_selector("[data-testid='filter-post-published'] svg") }

      published_icon = published_row.find("[data-testid='filter-post-published'] svg").native.inner_html
      draft_icon     = draft_row.find("[data-testid='filter-post-published'] svg").native.inner_html
      expect(published_icon).not_to eq(draft_icon)
    end
  end
end
