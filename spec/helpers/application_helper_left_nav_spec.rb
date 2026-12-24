# spec/helpers/application_helper_left_nav_spec.rb
require "rails_helper"

# A left nav link is marked active, for the eye and for screen readers, on the exact page it goes to
# (Snag #7, Nik's choice 2026-12-24: exact page, not the section). A link with parameters (My Published
# Recipes) matches the page's parameters too; a plain link gives way to the links named in yields_to.
RSpec.describe ApplicationHelper, type: :helper do
  let(:active) { { class: "left-nav-link left-nav-link--active", aria: { current: "page" } } }
  let(:plain) { { class: "left-nav-link", aria: {} } }

  def visit_page(path, params = {})
    controller.request.path = path
    controller.request.query_string = params.to_query
    allow(controller.request).to receive(:query_parameters).and_return(params.stringify_keys)
  end

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Marks the link to the current page active, with aria-current" do
      visit_page("/recipes/filter")
      expect(helper.left_nav_link_attrs("/recipes/filter")).to eq(active)
    end

    it "Marks a link with parameters active when the page has the same parameters" do
      visit_page("/recipes/filter", chef_id: "7", published: "published")
      expect(helper.left_nav_link_attrs("/recipes/filter?chef_id=7&published=published")).to eq(active)
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Leaves a link to another page plain" do
      visit_page("/recipes/filter")
      expect(helper.left_nav_link_attrs("/recipes/browse_by_cuisine")).to eq(plain)
    end

    it "Leaves a link with parameters plain when the page's parameters differ" do
      visit_page("/recipes/filter", chef_id: "7", published: "draft")
      expect(helper.left_nav_link_attrs("/recipes/filter?chef_id=7&published=published")).to eq(plain)
    end

    it "Leaves a plain link plain when a link it yields to matches the page" do
      visit_page("/recipes/filter", chef_id: "7", published: "published")
      expect(helper.left_nav_link_attrs("/recipes/filter", yields_to: [ "/recipes/filter?chef_id=7&published=published" ]))
        .to eq(plain)
    end
  end

  # 3) Alternative Paths ───────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Keeps a plain link active on its page with other filters applied" do
      visit_page("/recipes/filter", cuisine_id: "3")
      expect(helper.left_nav_link_attrs("/recipes/filter", yields_to: [ "/recipes/filter?chef_id=7&published=published" ]))
        .to eq(active)
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Ignores blank parameters, the parameters' order and the page number" do
      visit_page("/recipes/filter", published: "published", category_id: "", chef_id: "7", page: "2")
      expect(helper.left_nav_link_attrs("/recipes/filter?chef_id=7&published=published")).to eq(active)
    end
  end
end
