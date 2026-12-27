# spec/requests/eager_loading_spec.rb

require "rails_helper"

# List pages that render one row/card per record must eager-load everything
# each row touches — Bullet (dev only) flagged these as N+1s during manual
# testing. Two records per page is the minimum Bullet needs to spot one.
RSpec.describe "Eager loading", type: :request do
  let(:adam) { create(:user, :admin) }

  # Two threads with one reply each, every commenter with a profile image: enough for Bullet to see
  # a per-comment query for the author or their image.
  def add_comment_threads(commentable)
    uno     = create(:user, :with_profile_image, first_name: "Uno", last_name: "User")
    ulrika  = create(:user, :with_profile_image, first_name: "Ulrika", last_name: "User")
    charlie = create(:user, :content_creator, :with_profile_image, first_name: "Charlie", last_name: "Content Creator")
    chris   = create(:user, :content_creator, :with_profile_image, first_name: "Chris", last_name: "Content Creator")
    first = create(:comment, commentable: commentable, user: uno, body: "Thread 1.")
    create(:comment, commentable: commentable, user: ulrika, parent: first, body: "Reply 1.")
    second = create(:comment, commentable: commentable, user: charlie, body: "Thread 2.")
    create(:comment, commentable: commentable, user: chris, parent: second, body: "Reply 2.")
  end

  def comment_thumbnails
    Nokogiri::HTML(response.body).css("[data-testid='comments-panel'] .table-thumbnail--person").size
  end

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    before { sign_in_as(adam) }

    it "Loads Filter Blog Posts without N+1 queries" do
      create_list(:blog_post, 2)

      without_n_plus_one_queries { get filter_blog_posts_path }

      expect(response).to have_http_status(:ok)
    end

    it "Loads a Browse Blog Posts preview panel without N+1 queries" do
      category = create(:blog_category)
      create_list(:blog_post, 2, blog_category: category)

      without_n_plus_one_queries { get blog_posts_path(category_id: category.slug) }

      expect(response).to have_http_status(:ok)
    end

    # Snag #171: with images, Browse must load the attachment and blob only, not each blob's variant records
    # and preview image (with_attached_blog_image did).
    it "Loads a Browse Blog Posts preview panel with images without unused eager loads" do
      category = create(:blog_category)
      2.times do
        post = create(:blog_post, :published, :unrestricted, blog_category: category)
        post.blog_image.attach(io: File.open(Rails.root.join("spec/fixtures/files/test_image.jpg")),
                               filename: "test_image.jpg", content_type: "image/jpeg")
      end

      without_n_plus_one_queries { get blog_posts_path(category_id: category.slug) }

      expect(response).to have_http_status(:ok)
      expect(Nokogiri::HTML(response.body).css("[data-testid='browse-post-card'] img").size).to be >= 2
    end

    it "Loads Filter Recipes without N+1 queries" do
      create_list(:recipe, 2, :published, cuisines: create_list(:cuisine, 2))

      without_n_plus_one_queries { get filter_recipes_path }

      expect(response).to have_http_status(:ok)
    end

    it "Loads a Filter Recipes SQL query on Language and ingredients without N+1 queries" do
      create_list(:recipe, 2, :published)

      without_n_plus_one_queries do
        get filter_recipes_path(mode: "sql", query: 'language != "x" AND ingredients CONTAINS "onion"', sort: "chef")
      end

      expect(response).to have_http_status(:ok)
    end

    it "Loads a Browse Recipes By Cuisine preview panel without N+1 queries" do
      cuisine = create(:cuisine)
      create_list(:recipe, 2, :published, cuisines: [ cuisine, create(:cuisine) ])

      without_n_plus_one_queries { get browse_by_cuisine_recipes_path(cuisine_id: cuisine.slug) }

      expect(response).to have_http_status(:ok)
    end

    it "Loads Find Recipes By Ingredients without N+1 queries" do
      2.times do
        create(:recipe, :published, cuisines: create_list(:cuisine, 2),
          ingredient_sections_attributes: { "0" => { ingredients_attributes: {
            "0" => { quantity: "1", name: "Garlic" }, "1" => { quantity: "1", name: "Cream" } } } })
      end

      without_n_plus_one_queries { get find_by_ingredients_recipes_path(ingredients: [ "garlic", "cream" ]) }

      expect(response).to have_http_status(:ok)
    end

    it "Loads and saves the Edit A Recipe form without N+1 queries" do
      cuisines   = create_list(:cuisine, 2)
      food_types = create_list(:food_type, 2)
      recipe = create(:recipe, user: adam, cuisines: cuisines, food_types: food_types, ingredient_sections_attributes: {
        "0" => { heading: "Sauce",   ingredients_attributes: { "0" => { quantity: "1", name: "Butter" } } },
        "1" => { heading: "Topping", ingredients_attributes: { "0" => { quantity: "1", name: "Cheese" } } }
      })
      choices = { cuisine_ids: cuisines.reverse.map(&:id), food_type_ids: food_types.reverse.map(&:id) }

      without_n_plus_one_queries { get edit_recipe_path(recipe) }
      expect(response).to have_http_status(:ok)

      without_n_plus_one_queries { patch recipe_path(recipe), params: { recipe: choices.merge(title: "") } }
      expect(response).to have_http_status(:unprocessable_entity)

      without_n_plus_one_queries { patch recipe_path(recipe), params: { recipe: choices.merge(title: "Renamed") } }
      expect(response).to redirect_to(recipe_path(recipe.reload))
    end

    it "Loads Filter People and Events without N+1 queries" do
      create_list(:event, 2)

      without_n_plus_one_queries { get filter_people_events_path }

      expect(response).to have_http_status(:ok)
    end

    it "Loads the Dossier Timeline without N+1 queries" do
      2.times do
        engagement = create(:dossier_engagement, user: adam)
        create_list(:dossier_assignment, 2, engagement: engagement)
      end

      without_n_plus_one_queries { get dossier_engagements_path }

      expect(response).to have_http_status(:ok)
    end

    it "Loads an Assignment's Achievements and their Skills without N+1 queries" do
      assignment = create(:dossier_assignment, engagement: create(:dossier_engagement, user: adam),
                                               test_tools_na: false, test_tools_text: "Jira")
      create(:dossier_achievement, assignment: assignment, skills_text: "Jira, Excel")
      create(:dossier_achievement, assignment: assignment, skills_text: "Selenium")

      without_n_plus_one_queries { get dossier_assignment_path(assignment) }

      expect(response).to have_http_status(:ok)
    end

    it "Updates an Achievement, adding its Tech Skills to the Tech Stack, without N+1 queries" do
      assignment = create(:dossier_assignment, engagement: create(:dossier_engagement, user: adam),
                                               test_tools_na: false, test_tools_text: "Jira")
      achievement = create(:dossier_achievement, assignment: assignment, skills_text: "Jira")
      create(:dossier_skill, name: "Selenium", parent: create(:dossier_skill, name: "Selenium Family"))

      without_n_plus_one_queries do
        patch dossier_achievement_path(achievement), params: { dossier_achievement: { skills_text: "Jira, Excel, Selenium, Postman" } }
      end

      expect(assignment.reload.skills.map(&:name)).to include("Excel", "Selenium", "Postman")
    end

    it "Edits, updates, deletes and restores an Assignment without loading what it doesn't use" do
      assignment = create(:dossier_assignment, engagement: create(:dossier_engagement, user: adam),
                                               test_tools_na: false, test_tools_text: "Jira, Selenium")
      2.times { create(:dossier_achievement, assignment: assignment, skills_text: "Jira, Excel") }

      without_n_plus_one_queries { get edit_dossier_assignment_path(assignment) }
      without_n_plus_one_queries { patch dossier_assignment_path(assignment), params: { dossier_assignment: { project: "Upgrade" } } }
      without_n_plus_one_queries { delete dossier_assignment_path(assignment) }
      without_n_plus_one_queries { post restore_dossier_assignment_path(assignment) }

      expect(assignment.reload).to have_attributes(project: "Upgrade", deleted_at: nil)
    end

    it "Loads an Assignment's Tech Stack, Training, Vendors and Customers without N+1 queries" do
      testing = create(:dossier_skill_category, name: "Testing", position: 1)
      tools = create(:dossier_skill_category, name: "Test Tools", parent: testing)
      systems = create(:dossier_skill_category, name: "Operating Systems")
      microsoft = create(:dossier_organisation, name: "Microsoft")
      windows = create(:dossier_skill, name: "Windows", skill_category: systems, vendor: microsoft, show_vendor_in_name: true)
      %w[XP 7].each { |version| create(:dossier_skill, name: version, skill_category: systems, parent: windows) }
      %w[Jira Qtest].each { |name| create(:dossier_skill, name: name, skill_category: tools, vendor: microsoft) }
      engagement = create(:dossier_engagement, user: adam)
      assignment = create(:dossier_assignment, engagement: engagement,
                                               systems_under_test_na: false, systems_under_test_text: "Ticketing, Portal",
                                               test_tools_na: false, test_tools_text: "Jira, Qtest",
                                               operating_systems_na: false, operating_systems_text: "Windows (XP, 7)")
      2.times do
        create(:dossier_credential, user: adam, engagement: engagement, assignment: assignment, skills_text: "Jira, Qtest",
                                    provider: create(:dossier_organisation))
        create(:dossier_assignment_partner, assignment: assignment)
        create(:dossier_assignment_partner, :customer, assignment: assignment)
      end

      without_n_plus_one_queries { get dossier_assignment_path(assignment) }

      expect(response).to have_http_status(:ok)
    end

    it "Loads the Achievements page without N+1 queries" do
      2.times do
        assignment = create(:dossier_assignment, engagement: create(:dossier_engagement, user: adam))
        create(:dossier_achievement, assignment: assignment, skills_text: "Jira")
        create(:dossier_achievement, assignment: assignment, skills_text: "Excel")
      end

      without_n_plus_one_queries { get dossier_achievements_path }

      expect(response).to have_http_status(:ok)
    end

    it "Loads Deleted Achievements without N+1 queries" do
      2.times do
        assignment = create(:dossier_assignment, engagement: create(:dossier_engagement, user: adam))
        create(:dossier_achievement, assignment: assignment).soft_delete!
      end

      without_n_plus_one_queries { get deleted_dossier_achievements_path }

      expect(response).to have_http_status(:ok)
    end

    it "Loads My Career › Skills without N+1 queries" do
      2.times do
        assignment = create(:dossier_assignment, engagement: create(:dossier_engagement, user: adam),
                                                 test_tools_na: false, test_tools_text: "Jira, Excel")
        create(:dossier_achievement, assignment: assignment, skills_text: "Selenium")
      end

      without_n_plus_one_queries { get dossier_my_skills_path }

      expect(response).to have_http_status(:ok)
    end

    context "with Skills in sub-categories" do
      let(:protocols) { create(:dossier_skill_category, name: "Protocols & Standards") }

      before do
        %w[VoIP Web].each_with_index do |name, i|
          sub = create(:dossier_skill_category, name: name, parent: protocols)
          create_list(:dossier_skill, 2, skill_category: sub)
          create(:dossier_skill, name: "Direct #{i}", skill_category: protocols)
        end
        create(:dossier_assignment, engagement: create(:dossier_engagement, user: adam), other_tools_na: false,
                                    other_tools_text: Dossier::Skill.pluck(:name).join(", "))
      end

      it "Loads a top-level Skill Category page without N+1 queries" do
        without_n_plus_one_queries { get dossier_skill_category_path(protocols) }

        expect(response).to have_http_status(:ok)
      end

      it "Loads the Skills and Skill Categories indexes without N+1 queries" do
        without_n_plus_one_queries { get dossier_skills_path }
        without_n_plus_one_queries { get dossier_skill_categories_path }

        expect(response).to have_http_status(:ok)
      end

      it "Loads My Career › Skills grouped by sub-category without N+1 queries" do
        without_n_plus_one_queries { get dossier_my_skills_path }

        expect(response).to have_http_status(:ok)
      end
    end

    context "with Skills shown with their vendor's name" do
      let(:category) { create(:dossier_skill_category) }
      let(:assignment) do
        create(:dossier_assignment, engagement: create(:dossier_engagement, user: adam), other_tools_na: false,
                                    other_tools_text: Dossier::Skill.pluck(:name).join(", "))
      end

      before do
        %w[Microsoft Oracle].each do |vendor|
          organisation = create(:dossier_organisation, name: vendor)
          create_list(:dossier_skill, 2, skill_category: category, vendor: organisation, show_vendor_in_name: true)
        end
        create(:dossier_achievement, assignment: assignment, skills_text: Dossier::Skill.pluck(:name).join(", "))
      end

      it "Loads the Skills index, a Skill Category and My Skills without N+1 queries" do
        without_n_plus_one_queries { get dossier_skills_path }
        without_n_plus_one_queries { get dossier_skill_category_path(category) }
        without_n_plus_one_queries { get dossier_my_skills_path }

        expect(response).to have_http_status(:ok)
      end

      it "Loads an Assignment, its Achievements and the Achievements page without N+1 queries" do
        without_n_plus_one_queries { get dossier_assignment_path(assignment) }
        without_n_plus_one_queries { get dossier_achievements_path }

        expect(response).to have_http_status(:ok)
      end

      it "Builds the master CV without N+1 queries" do
        create(:dossier_profile, user: adam)

        without_n_plus_one_queries { get dossier_master_cv_path }

        expect(response).to have_http_status(:ok)
      end
    end

    it "Loads a Skill page with your experience without N+1 queries" do
      2.times do
        assignment = create(:dossier_assignment, engagement: create(:dossier_engagement, user: adam),
                                                 test_tools_na: false, test_tools_text: "Jira")
        create(:dossier_achievement, assignment: assignment, skills_text: "Jira")
        create(:dossier_credential, user: adam, provider: create(:dossier_organisation), assignment: assignment,
                                    skills_text: "Jira")
      end

      without_n_plus_one_queries { get dossier_skill_path(Dossier::Skill.find_by!(name: "Jira")) }

      expect(response).to have_http_status(:ok)
    end

    it "Loads a technical Skill's Contributions without N+1 queries" do
      create_list(:dossier_contribution, 3, user: adam, skills_text: "Jira", event: nil)
      2.times { create(:dossier_contribution, user: adam, skills_text: "Jira", event: create(:dossier_organisation)) }

      without_n_plus_one_queries { get dossier_skill_path(Dossier::Skill.find_by!(name: "Jira")) }

      expect(response).to have_http_status(:ok)
    end

    it "Loads a Soft Skill's examples, My Career › Soft Skills and Achievement rows without N+1 queries" do
      Dossier::SoftSkills.seed!
      soft_ids = Dossier::Skill.soft.where(name: [ "Leadership", "Knowledge Sharing" ]).ids
      assignments = Array.new(3) do
        assignment = create(:dossier_assignment, engagement: create(:dossier_engagement, user: adam),
                                                 client: create(:dossier_organisation), role: create(:dossier_role))
        2.times do
          create(:dossier_achievement, assignment: assignment, skills_text: "Jira", soft_skill_ids: soft_ids,
                                       situation: "Context", impact: "Result")
        end
        create(:dossier_contribution, user: adam, event: create(:dossier_organisation), soft_skill_ids: soft_ids)
        assignment
      end

      without_n_plus_one_queries { get dossier_skill_path(Dossier::Skill.find_by!(name: "Leadership")) }
      expect(response).to have_http_status(:ok)
      without_n_plus_one_queries { get dossier_soft_skills_path }
      expect(response).to have_http_status(:ok)
      without_n_plus_one_queries { get dossier_my_skills_path }
      expect(response).to have_http_status(:ok)
      without_n_plus_one_queries { get dossier_assignment_path(assignments.first) }
      expect(response).to have_http_status(:ok)
      without_n_plus_one_queries { get dossier_achievements_path }
      expect(response).to have_http_status(:ok)
    end

    it "Loads Contributions, a Contribution and its Edit page without N+1 queries" do
      engagement = create(:dossier_engagement, user: adam)
      talks = Array.new(3) do |n|
        create(:dossier_contribution, user: adam, kind: n.zero? ? "article" : "talk", event: create(:dossier_organisation),
                                      engagement: engagement, skills_text: "Robot Framework, Knowledge Sharing",
                                      files: [ Rack::Test::UploadedFile.new(file_fixture("test_image.png"), "image/png") ])
      end

      without_n_plus_one_queries { get dossier_contributions_path }
      expect(response).to have_http_status(:ok)
      without_n_plus_one_queries { get dossier_contribution_path(talks.last) }
      expect(response).to have_http_status(:ok)
      without_n_plus_one_queries { get edit_dossier_contribution_path(talks.last) }
      expect(response).to have_http_status(:ok)
    end

    it "Loads My Career › Credentials without N+1 queries" do
      2.times do
        assignment = create(:dossier_assignment, engagement: create(:dossier_engagement, user: adam))
        create(:dossier_credential, user: adam, provider: create(:dossier_organisation), assignment: assignment,
                                    skills_text: "Jira, Excel")
        create(:dossier_credential, user: adam, engagement: create(:dossier_engagement, user: adam), skills_text: "Scrum")
        create(:dossier_credential, :certification, user: adam, provider: create(:dossier_organisation))
      end

      without_n_plus_one_queries { get dossier_credentials_path }

      expect(response).to have_http_status(:ok)
    end

    it "Loads a Credential with certificate previews, and Browse and Filter Courses, without N+1 queries" do
      credential = nil
      2.times do
        assignment = create(:dossier_assignment, engagement: create(:dossier_engagement, user: adam))
        provider = create(:dossier_organisation)
        credential = create(:dossier_credential, user: adam, provider: provider, assignment: assignment, skills_text: "Jira, Excel")
        create(:dossier_credential, user: adam, provider: provider, status: "in_progress", end_on: nil,
                                    engagement: create(:dossier_engagement, user: adam), skills_text: "Scrum")
        create(:dossier_credential, user: adam, provider: provider, status: "todo", start_on: nil, end_on: nil)
        create(:dossier_credential, user: adam, engagement: create(:dossier_engagement, user: adam), skills_text: "Chef")
      end
      credential.files.attach([ fixture_file_upload("test_image.png", "image/png"),
                                fixture_file_upload("test_certificate.pdf", "application/pdf") ])

      [ dossier_credential_path(credential), dossier_browse_courses_path,
        dossier_browse_courses_path(provider_id: credential.provider.to_param),
        dossier_filter_courses_path, dossier_filter_courses_path(sort: "skills", status: "in_progress"),
        dossier_credentials_path(sort: "taken_during", direction: "desc") ].each do |path|
        without_n_plus_one_queries { get path }
        expect(response).to have_http_status(:ok)
      end
    end

    it "Loads a Credential's Show (for another user), Edit, Update and Delete without unused eager loading" do
      credential = create(:dossier_credential, user: create(:user, :content_creator), classification: "unrestricted",
                                               skills_text: "Jira, Excel", provider: create(:dossier_organisation))
      credential.files.attach([ fixture_file_upload("test_image.png", "image/png"),
                                fixture_file_upload("test_certificate.pdf", "application/pdf") ])
      chris = create(:user, :content_creator)
      plain = create(:dossier_credential, user: adam, skills_text: "Scrum")
      sign_in_as(chris)
      without_n_plus_one_queries { get dossier_credential_path(credential) }
      expect(response).to have_http_status(:ok)

      sign_in_as(adam)
      without_n_plus_one_queries { get dossier_credential_path(plain) }
      without_n_plus_one_queries { get edit_dossier_credential_path(credential) }
      without_n_plus_one_queries { patch dossier_credential_path(credential), params: { dossier_credential: { title: "Renamed" } } }
      expect(response).to redirect_to(dossier_credential_path(credential))
      without_n_plus_one_queries { delete dossier_credential_path(credential) }
      expect(response).to have_http_status(:redirect)
    end

    it "Loads My Career › Experience without N+1 queries" do
      2.times do
        engagement = create(:dossier_engagement, user: adam, start_month: "2015-01", end_month: "2022-12")
        2.times do
          create(:dossier_assignment, engagement: engagement, client: create(:dossier_organisation, industry: create(:dossier_industry)),
                                      start_month: "2016-01", end_month: "2016-12")
        end
      end

      without_n_plus_one_queries { get dossier_experience_path }

      expect(response).to have_http_status(:ok)
    end

    it "Loads Download Master CV and its Word and PDF downloads without N+1 queries" do
      create(:dossier_profile, user: adam, location: create(:dossier_location))
      2.times do
        engagement = create(:dossier_engagement, user: adam, start_month: "2015-01", end_month: "2022-12")
        2.times do
          assignment = create(:dossier_assignment, engagement: engagement, location: create(:dossier_location),
                                                   start_month: "2016-01", end_month: "2016-12",
                                                   test_tools_na: false, test_tools_text: "Jira, Excel")
          create_list(:dossier_achievement, 2, assignment: assignment, skills_text: "Selenium")
        end
        create(:dossier_credential, :certification, user: adam, provider: create(:dossier_organisation))
        create(:dossier_credential, user: adam, provider: create(:dossier_organisation))
        create(:dossier_contribution, user: adam, event: create(:dossier_organisation))
      end

      [ dossier_master_cv_path, docx_dossier_master_cv_path, pdf_dossier_master_cv_path ].each do |path|
        without_n_plus_one_queries { get path }
        expect(response).to have_http_status(:ok)
      end
    end

    it "Loads a CV Variant, its Edit Selection and its downloads without N+1 queries" do
      create(:dossier_profile, user: adam)
      variant = create(:dossier_cv_variant, user: adam, show_tech_stack: true)
      2.times do |n|
        engagement = create(:dossier_engagement, user: adam, start_month: "20#{10 + (n * 8)}-01", end_month: "20#{14 + (n * 8)}-12")
        2.times do
          assignment = create(:dossier_assignment, engagement: engagement, location: create(:dossier_location),
                                                   start_month: "20#{10 + (n * 8)}-01", end_month: "20#{11 + (n * 8)}-12",
                                                   test_tools_na: false, test_tools_text: "Jira, Excel")
          create_list(:dossier_achievement, 2, assignment: assignment, skills_text: "Selenium")
          variant.items.create!(item: assignment, included: true)
        end
        create(:dossier_credential, :certification, user: adam, provider: create(:dossier_organisation))
        create(:dossier_credential, user: adam, provider: create(:dossier_organisation))
        variant.items.create!(item: create(:dossier_contribution, user: adam, event: create(:dossier_organisation)), included: true)
      end
      create(:dossier_cv_variant, user: adam)

      [ dossier_cv_variants_path, dossier_cv_variant_path(variant), selection_dossier_cv_variant_path(variant),
        docx_dossier_cv_variant_path(variant), pdf_dossier_cv_variant_path(variant) ].each do |path|
        without_n_plus_one_queries { get path }
        expect(response).to have_http_status(:ok)
      end
    end

    it "Loads an Assignment's Colleagues, Vendors, Customers and their Staff without N+1 queries" do
      assignment = create(:dossier_assignment, engagement: create(:dossier_engagement, user: adam),
                                               test_tools_na: false, test_tools_text: "Jira")
      create(:dossier_achievement, assignment: assignment, skills_text: "Jira")
      create_list(:dossier_colleague, 2, assignment: assignment)
        .each { |colleague| colleague.person.image.attach(file_fixture("test_image.jpg")) }
      create_list(:dossier_assignment_partner, 2, assignment: assignment)
        .each { |vendor| create_list(:dossier_staff_member, 2, assignment_partner: vendor) }
        .flat_map(&:staff_members).each { |staff| staff.person.image.attach(file_fixture("test_image.png")) }
      create_list(:dossier_assignment_partner, 2, :customer, assignment: assignment)
        .each { |customer| create(:dossier_staff_member, assignment_partner: customer) }

      without_n_plus_one_queries { get dossier_assignment_path(assignment) }

      expect(response).to have_http_status(:ok)
    end

    it "Loads the Timeline, an Engagement, an Assignment and the Organisations with their logos without N+1 queries" do
      logo = ->(name) { create(:dossier_organisation, name: name).tap { |org| org.logo.attach(file_fixture("test_image.png")) } }
      engagements = Array.new(2) do |i|
        create(:dossier_engagement, user: adam, employer: logo.("Employer #{i}")).tap do |engagement|
          2.times { |j| create(:dossier_assignment, engagement: engagement, client: logo.("Client #{i}#{j}")) }
        end
      end
      create(:dossier_organisation, name: "No Logo")

      without_n_plus_one_queries { get dossier_engagements_path }
      without_n_plus_one_queries { get dossier_engagement_path(engagements.first) }
      without_n_plus_one_queries { get dossier_assignment_path(engagements.first.assignments.first) }
      without_n_plus_one_queries { get dossier_organisations_path }

      expect(response).to have_http_status(:ok)
    end

    it "Loads a filtered Timeline, with hidden Engagements, without N+1 or unused eager loading" do
      logo = ->(name) { create(:dossier_organisation, name: name).tap { |org| org.logo.attach(file_fixture("test_image.png")) } }
      [ nil, :personal ].each do |trait|
        2.times do |i|
          engagement = create(:dossier_engagement, *[ trait ].compact, user: adam, employer: logo.("Employer #{trait} #{i}"))
          2.times { |j| create(:dossier_assignment, engagement: engagement, client: logo.("Client #{trait} #{i}#{j}")) }
        end
      end

      without_n_plus_one_queries { get dossier_engagements_path(kinds: [ "", "professional" ]) }
      without_n_plus_one_queries { get dossier_engagements_path(kinds: [ "", "personal" ]) }
      without_n_plus_one_queries { get dossier_engagements_path(kinds: [ "" ]) }

      expect(response).to have_http_status(:ok)
    end

    it "Loads a Gap and a Bench period without N+1 or unused eager loading" do
      older = create(:dossier_engagement, user: adam, start_month: "2015-01", end_month: "2016-12")
      newer = create(:dossier_engagement, :permanent, user: adam, start_month: "2018-01", end_month: "2020-12")
      create(:dossier_engagement, :personal, user: adam, start_month: "2016-01", end_month: "2016-06")
      create(:dossier_assignment, engagement: older, start_on: older.start_on, end_month: "2015-01")
      newer.assignments.sole.update!(end_month: "2018-01") # bench is a permanent job's only

      without_n_plus_one_queries { get dossier_period_path(from: "2017-01-01", to: "2017-12-31") }
      expect(response).to have_http_status(:ok)
      without_n_plus_one_queries { get dossier_period_path(from: "2018-02-01", to: "2020-12-31") }
      expect(response).to have_http_status(:ok)
    end

    it "Loads an Employment Type's Engagements, with logos, without N+1 queries" do
      type = create(:dossier_employment_type, name: "Consultant")
      logo = ->(name) { create(:dossier_organisation, name: name).tap { |org| org.logo.attach(file_fixture("test_image.png")) } }
      2.times do |i|
        engagement = create(:dossier_engagement, user: adam, employment_type: type, employer: logo.("Employer #{i}"))
        2.times { |j| create(:dossier_assignment, engagement: engagement, client: logo.("Client #{i}#{j}")) }
      end

      without_n_plus_one_queries { get dossier_employment_type_path(type) }

      expect(response).to have_http_status(:ok)
    end

    it "Loads an Engagement's Colleagues without N+1 queries" do
      engagement = create(:dossier_engagement, user: adam)
      create_list(:dossier_engagement_colleague, 3, engagement: engagement)
        .each { |colleague| colleague.person.update!(linkedin_url: "https://www.linkedin.com/in/#{colleague.person.slug}") }
        .each { |colleague| colleague.person.image.attach(file_fixture("test_image.jpg")) }

      without_n_plus_one_queries { get dossier_engagement_path(engagement) }

      expect(response).to have_http_status(:ok)
    end

    it "Loads an Engagement's Contributions without N+1 queries" do
      engagement = create(:dossier_engagement, user: adam)
      2.times do
        create(:dossier_contribution, user: adam, engagement: engagement, event: create(:dossier_organisation),
                                      skills_text: "Robot Framework, Knowledge Sharing")
      end

      without_n_plus_one_queries { get dossier_engagement_path(engagement) }

      expect(response).to have_http_status(:ok)
    end

    it "Loads an Organisation's Vendor and Customer Assignments without N+1 queries" do
      pwc = create(:dossier_organisation, name: "PwC")
      engagement = create(:dossier_engagement, user: adam)
      2.times do
        create(:dossier_assignment_partner, organisation: pwc, assignment: create(:dossier_assignment, engagement: engagement))
        create(:dossier_assignment_partner, :customer, organisation: pwc,
                                                       assignment: create(:dossier_assignment, engagement: engagement))
      end

      without_n_plus_one_queries { get dossier_organisation_path(pwc) }

      expect(response).to have_http_status(:ok)
    end

    it "Loads a Skill Category's Skills, their versions and your years without N+1 queries" do
      databases = create(:dossier_skill_category, name: "Databases")
      oracle = create(:dossier_skill, name: "Oracle", skill_category: databases)
      create_list(:dossier_skill, 2, skill_category: databases, parent: oracle)
      create(:dossier_assignment, engagement: create(:dossier_engagement, user: adam),
                                  other_tools_na: false, other_tools_text: oracle.versions.map(&:name).join(", "))

      without_n_plus_one_queries { get dossier_skill_category_path(databases) }

      expect(response).to have_http_status(:ok)
    end

    it "Loads an Organisation's Credentials without N+1 queries" do
      ni = create(:dossier_organisation, name: "National Instruments")
      create_list(:dossier_credential, 2, user: adam, provider: ni)

      without_n_plus_one_queries { get dossier_organisation_path(ni) }

      expect(response).to have_http_status(:ok)
    end

    it "Loads an Engagement page with its Assignments without N+1 queries" do
      engagement = create(:dossier_engagement, user: adam, start_month: "2019-01", end_month: "2022-12")
      create(:dossier_assignment, engagement: engagement, start_month: "2019-01", end_month: "2019-12")
      create(:dossier_assignment, engagement: engagement, start_month: "2021-01", end_month: "2022-12")

      without_n_plus_one_queries { get dossier_engagement_path(engagement) }

      expect(response).to have_http_status(:ok)
    end

    it "Loads an Engagement's Training without N+1 queries" do
      engagement = create(:dossier_engagement, user: adam)
      create_list(:dossier_credential, 2, user: adam, engagement: engagement, provider: create(:dossier_organisation))

      without_n_plus_one_queries { get dossier_engagement_path(engagement) }

      expect(response).to have_http_status(:ok)
    end

    it "Loads All Snags, with each Reporter's name, without N+1 queries" do
      create(:snag)
      create(:snag)

      without_n_plus_one_queries { get snag_snags_path }

      expect(response).to have_http_status(:ok)
    end

    it "Loads Deleted Blog Posts, with each post's authors, without N+1 queries" do
      authors = [ create(:user, :content_creator, first_name: "Charlie", last_name: "Content Creator"),
                  create(:user, :content_creator, first_name: "Chris", last_name: "Content Creator") ]
      authors.each { |author| create(:blog_post, deleted_at: 1.day.ago, authors: [ author ]) }

      without_n_plus_one_queries { get deleted_blog_posts_path }

      expect(response).to have_http_status(:ok)
      expect(response.body.scan('data-testid="deleted-blog-post-authors"').size).to eq(2)
      expect(response.body).to include("Charlie Content Creator", "Chris Content Creator")
    end

    def two_exportable_posts(category)
      2.times do
        post = create(:blog_post, :published, :unrestricted, blog_category: category, authors: [ create(:user) ])
        create(:like, likeable: post, user: create(:user))
        post.blog_image.attach(io: File.open(Rails.root.join("spec/fixtures/files/test_image.jpg")),
                               filename: "test_image.jpg", content_type: "image/jpeg")
      end
    end

    def zip_entry_names(body)
      names = []
      Zip::File.open_buffer(body) { |zip| zip.each { |entry| names << entry.name } }
      names
    end

    it "Downloads Blog Post PDFs, with authors, reactions and images, without N+1 queries" do
      two_exportable_posts(create(:blog_category))

      without_n_plus_one_queries { get pdfs_blog_exports_path }

      expect(response.media_type).to eq("application/zip")
      expect(zip_entry_names(response.body).count { |name| name.end_with?(".pdf") }).to eq(2)
    end

    it "Downloads the full Blog Post export, with images, without N+1 queries" do
      category = create(:blog_category)
      two_exportable_posts(category)

      without_n_plus_one_queries { get full_blog_exports_path(category_id: category.slug) }

      expect(response.media_type).to eq("application/zip")
      expect(zip_entry_names(response.body).count { |name| name.end_with?(".jpg") }).to eq(2)
    end

    it "Updates a person's description, leaving two social media accounts alone, without unused eager loading" do
      person = create(:person, user: adam)
      create_list(:person_social_media_account, 2, person: person)

      without_n_plus_one_queries { patch person_path(person), params: { person: { description: "Renamed" } } }

      expect(response).to redirect_to(person_path(person))
      expect(person.reload.description).to eq("Renamed")
      expect(person.person_social_media_accounts.count).to eq(2)
    end

    it "Updates two social media accounts' usernames without N+1 or unused eager loading" do
      person = create(:person, user: adam)
      accounts = create_list(:person_social_media_account, 2, person: person)

      without_n_plus_one_queries do
        patch person_path(person), params: { person: { person_social_media_accounts_attributes:
          accounts.each_with_index.to_h { |account, i| [ i.to_s, { id: account.id, username: "new_#{i}" } ] } } }
      end

      expect(response).to redirect_to(person_path(person))
      expect(accounts.map { |account| account.reload.username }).to eq(%w[new_0 new_1])
    end

    it "Saves the edit form as sent, every account with its unchanged platform, without unused eager loading" do
      person = create(:person, user: adam)
      accounts = create_list(:person_social_media_account, 2, person: person)

      without_n_plus_one_queries do
        patch person_path(person), params: { person: { person_social_media_accounts_attributes:
          accounts.each_with_index.to_h do |account, i|
            [ i.to_s, { id: account.id, social_media_platform_id: account.social_media_platform_id, username: "same_#{i}" } ]
          end } }
      end

      expect(response).to redirect_to(person_path(person))
      expect(accounts.map { |account| account.reload.username }).to eq(%w[same_0 same_1])
    end

    it "Shows a person's edit form again, after two accounts were given one platform, without N+1 queries" do
      person = create(:person, user: adam)
      accounts = create_list(:person_social_media_account, 2, person: person)
      platform_id = accounts.first.social_media_platform_id

      without_n_plus_one_queries do
        patch person_path(person), params: { person: { person_social_media_accounts_attributes:
          accounts.each_with_index.to_h { |account, i| [ i.to_s, { id: account.id, social_media_platform_id: platform_id } ] } } }
      end

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.body).to include("can only include one account per platform")
    end

    it "Shows a person's edit form again, after a blank first name, with both accounts' platforms, without N+1 queries" do
      person = create(:person, user: adam)
      accounts = create_list(:person_social_media_account, 2, person: person)

      without_n_plus_one_queries { patch person_path(person), params: { person: { first_name: "" } } }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.body).to include(*accounts.map { |account| account.social_media_platform.name })
    end

    it "Loads Settings › Contacts, with every section and a search, without N+1 queries (Snag #9)" do
      uno = create(:user, first_name: "Uno", last_name: "User")
      2.times { create(:contact, contact: uno, user: create(:user, :with_profile_image)) }    # incoming
      2.times { create(:contact, user: uno, contact: create(:user, :with_profile_image)) }    # outgoing
      2.times { create(:contact, user: uno, contact: create(:user, :with_profile_image), status: "confirmed") }
      create(:contact, user: create(:user, :with_profile_image), contact: uno, status: "confirmed")
      found = create_list(:user, 2, :with_profile_image, first_name: "Searchable")
      sign_in_as(uno)

      without_n_plus_one_queries { get contacts_path(q: "Searchable") }

      expect(response).to have_http_status(:ok)
      { "incoming-pending-contact-row" => 2, "outgoing-pending-contact-row" => 2, "my-contacts-row" => 3,
        "contact-search-result-row" => 2 }.each do |testid, rows|
        expect(response.body.scan(%(data-testid="#{testid}")).size).to eq(rows), testid
      end
      expect(response.body).to include(*found.map { |user| "connect-contact-#{user.id}" })
    end

    it "Loads a snag's comments, with each author, their profile image and the replies, without N+1 queries" do
      snag = create(:snag)
      add_comment_threads(snag)

      without_n_plus_one_queries { get snag_snag_path(snag) }

      expect(response).to have_http_status(:ok)
      expect(comment_thumbnails).to eq(4)
    end

    # Snag #170: the shared comments panel loads each author's profile image with them.
    it "Loads Show Blog Post's comments, with each author's profile image, without N+1 queries" do
      post = create(:blog_post)
      add_comment_threads(post)

      without_n_plus_one_queries { get blog_post_path(post) }

      expect(response).to have_http_status(:ok)
      expect(comment_thumbnails).to eq(4)
    end

    it "Loads Show Recipe's comments, with each author's profile image, without N+1 queries" do
      recipe = create(:recipe)
      add_comment_threads(recipe)

      without_n_plus_one_queries { get recipe_path(recipe) }

      expect(response).to have_http_status(:ok)
      expect(comment_thumbnails).to eq(4)
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Fails code that does have an N+1 query" do
      create_list(:blog_post, 2)

      expect {
        without_n_plus_one_queries { BlogPost.all.each { |post| post.user.email_address } }
      }.to raise_error(Bullet::Notification::UnoptimizedQueryError)
    end
  end

  # 3) Alternative Paths ───────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Loads Download Blog Posts without N+1 or unused eager loading" do
      sign_in_as(adam)
      create_list(:blog_post, 2)

      without_n_plus_one_queries { get blog_exports_path }

      expect(response).to have_http_status(:ok)
    end

    it "Loads a filtered Download Blog Posts without N+1 queries" do
      sign_in_as(adam)
      create_list(:blog_post, 2, :published)

      without_n_plus_one_queries { get blog_exports_path(published: "published") }

      expect(response).to have_http_status(:ok)
    end

    it "Loads Download Recipes and its CSV and PDF downloads without N+1 or unused eager loading" do
      sign_in_as(adam)
      create_list(:recipe, 2, :published, cuisines: create_list(:cuisine, 2))

      [ recipe_exports_path, csv_recipe_exports_path, pdfs_recipe_exports_path ].each do |path|
        without_n_plus_one_queries { get path }
        expect(response).to have_http_status(:ok)
      end
    end

    it "Loads Download People and Events without N+1 or unused eager loading" do
      sign_in_as(adam)
      create_list(:event, 2)

      without_n_plus_one_queries { get people_events_exports_path }

      expect(response).to have_http_status(:ok)
    end

    it "Loads Filter Blog Posts without N+1 queries for a guest" do
      create_list(:blog_post, 2, :unrestricted, :published)

      without_n_plus_one_queries { get filter_blog_posts_path }

      expect(response).to have_http_status(:ok)
    end

    it "Loads the Dossier Timeline without N+1 queries when Assignments have no Role" do
      2.times do
        engagement = create(:dossier_engagement, user: adam)
        create_list(:dossier_assignment, 2, engagement: engagement, role: nil)
      end
      sign_in_as(adam)

      without_n_plus_one_queries { get dossier_engagements_path }

      expect(response).to have_http_status(:ok)
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Leaves Bullet as it was before the block (the suite guard, or BULLET_REPORT mode)" do
      settings = -> { [ Bullet.enable?, UniformNotifier::Raise.active?.present?, Bullet.unused_eager_loading_enable? ] }
      before = settings.call

      without_n_plus_one_queries { nil }

      expect(settings.call).to eq(before)
    end

    it "Runs this request spec under the suite guard: Bullet on, raising on N+1 queries only (Snag #6)" do
      skip "BULLET_REPORT mode records instead of guarding" if BulletReport.recording?

      expect(Bullet.enable?).to be(true)
      expect(UniformNotifier::Raise.active?).to be_present
      expect(Bullet.unused_eager_loading_enable?).to be(false)
    end

    it "Loads the Timeline and Engagement pages with split cards, career breaks and bench without N+1 or unused eager loading" do
      sign_in_as(adam)
      2.times do |i|
        contract = create(:dossier_engagement, user: adam, start_month: "201#{i * 4}-01", end_month: "201#{i * 4 + 3}-12")
        create(:dossier_assignment, engagement: contract, project: "First", start_month: "201#{i * 4}-01", end_month: "201#{i * 4}-06")
        create(:dossier_assignment, engagement: contract, project: "Second", start_month: "201#{i * 4 + 2}-01", end_month: "201#{i * 4 + 3}-12")
        create(:dossier_engagement, user: adam, start_month: "201#{i * 4 + 1}-01", end_month: "201#{i * 4 + 1}-06")
        create(:dossier_engagement, :career_break, user: adam, start_month: "201#{i * 4 + 1}-07", end_month: "201#{i * 4 + 1}-12")
      end
      consultancy = create(:dossier_engagement, :permanent, user: adam, start_month: "2020-01", end_month: "2021-12")
      consultancy.assignments.sole.update!(end_month: "2020-06", project: "Synced")
      create(:dossier_assignment, engagement: consultancy, project: "Later", start_month: "2021-01", end_month: "2021-12")

      without_n_plus_one_queries { get dossier_engagements_path }
      expect(response.body).to include("Career Break")
      Dossier::Engagement.where(user: adam).find_each do |engagement|
        without_n_plus_one_queries { get dossier_engagement_path(engagement) }
        expect(response).to have_http_status(:ok)
      end
    end

    it "Loads every page that heads Assignments without unused eager loading when each has a Project" do
      sign_in_as(adam)
      type = create(:dossier_employment_type, name: "Consultant")
      industry = create(:dossier_industry, name: "Government")
      role = create(:dossier_role, name: "Test Manager")
      pwc = create(:dossier_organisation, name: "PwC")
      jira = nil
      2.times do |i|
        engagement = create(:dossier_engagement, user: adam, employment_type: type)
        2.times do |j|
          assignment = create(:dossier_assignment, engagement: engagement, project: "Project #{i}#{j}", role: role,
                                                   client: create(:dossier_organisation, industry: industry),
                                                   test_tools_na: false, test_tools_text: "Jira")
          create(:dossier_achievement, assignment: assignment).soft_delete!
          create(:dossier_credential, user: adam, provider: create(:dossier_organisation), assignment: assignment, skills_text: "Jira")
          create(:dossier_assignment_partner, organisation: pwc, assignment: assignment)
        end
        jira = Dossier::Skill.find_by!(name: "Jira")
        [ dossier_engagement_path(engagement) ].each { |path| without_n_plus_one_queries { get path } }
      end

      [ dossier_engagements_path, dossier_employment_type_path(type), deleted_dossier_achievements_path,
        dossier_credentials_path, dossier_filter_courses_path, dossier_skill_path(jira),
        dossier_organisation_path(pwc), dossier_role_path(role), dossier_industry_path(industry) ].each do |path|
        without_n_plus_one_queries { get path }
        expect(response).to have_http_status(:ok)
      end
    end

    it "Loads Filter Recipes without unused eager loading when nothing matches" do
      sign_in_as(adam)
      create_list(:recipe, 2, :published)

      without_n_plus_one_queries { get filter_recipes_path(mode: "sql", query: 'title = "No Such Recipe"') }

      expect(response).to have_http_status(:ok)
    end

    it "Loads a Browse Recipes By Cuisine preview panel with recipe images without unused eager loading" do
      sign_in_as(adam)
      cuisine = create(:cuisine)
      create_list(:recipe, 2, :published, cuisines: [ cuisine ]).each do |recipe|
        recipe.recipe_image.attach(io: file_fixture("test_image.jpg").open, filename: "lasagna.jpg")
        recipe.recipe_image.variant(:thumbnail).processed
      end

      without_n_plus_one_queries { get browse_by_cuisine_recipes_path(cuisine_id: cuisine.slug) }

      expect(response).to have_http_status(:ok)
    end
  end
end
