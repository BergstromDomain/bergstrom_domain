require "rails_helper"

RSpec.describe "Left Nav", type: :feature do
  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    describe "Static Pages" do
      let(:uno) { create(:user) }

      before { sign_in_as(uno) }

      it "Is not present on the 'Home' page" do
        visit root_path
        expect(page).not_to have_selector("[data-testid='left-nav']")
      end

      it "Is not present on the 'About' page" do
        visit about_path
        expect(page).not_to have_selector("[data-testid='left-nav']")
      end

      it "Is not present on the 'Contact' page" do
        visit contact_path
        expect(page).not_to have_selector("[data-testid='left-nav']")
      end
    end

    context "When 'Gary Guest' visits the 'Events' index" do
      before { visit events_path }

      it "Shows the left nav" do
        expect(page).to have_selector("[data-testid='left-nav']")
      end

      it "Shows the 'Views H2' header" do
        within("[data-testid='left-nav']") do
          expect(page).to have_selector("[data-testid='left-nav-views-h2']")
        end
      end

      it "Shows the 'Occasions' group and link" do
        within("[data-testid='left-nav']") do
          expect(page).to have_selector("[data-testid='left-nav-event-tracker-h3']")
          expect(page).to have_link("Occasions", href: event_tracker_path)
        end
      end

      it "Shows the 'Events' group with calendar links" do
        within("[data-testid='left-nav']") do
          expect(page).to have_selector("[data-testid='left-nav-events-h3']")
          expect(page).to have_link("Events By Day",   href: events_by_day_path)
          expect(page).to have_link("Events By Week",  href: events_by_week_path)
          expect(page).to have_link("Events By Month", href: events_by_month_path)
        end
      end

      it "Shows the 'People' group and link" do
        within("[data-testid='left-nav']") do
          expect(page).to have_selector("[data-testid='left-nav-people-h3']")
          expect(page).to have_link("People", href: people_path)
        end
      end

      it "Shows the 'Reference Data' group and links" do
        within("[data-testid='left-nav']") do
          expect(page).to have_selector("[data-testid='left-nav-reference-data-h3']")
          expect(page).to have_link("Event Types", href: event_types_path)
          expect(page).to have_link("Social Media Platforms", href: social_media_platforms_path)
        end
      end

      it "Shows the 'Documentation' section with a 'How To' group and 'User Guide' link" do
        within("[data-testid='left-nav']") do
          expect(page).to have_selector("[data-testid='left-nav-documentation-h2']")
          expect(page).to have_selector("[data-testid='left-nav-how-to-h3']")
          expect(page).to have_link("User Guide", href: user_guide_path)
        end
      end

      it "Lists each of the app's own guide pages once they exist, instead of the single fallback link" do
        first_guide  = create(:guide_page, title: "Occasions Guide", app_section: "event_tracker")
        second_guide = create(:guide_page, title: "Events By Day Guide", app_section: "event_tracker")
        visit events_path
        within("[data-testid='left-nav']") do
          expect(page).to have_link("Occasions Guide", href: guide_page_path(first_guide))
          expect(page).to have_link("Events By Day Guide", href: guide_page_path(second_guide))
          expect(page).not_to have_link("User Guide", href: user_guide_path)
        end
      end

      it "Does not show the 'Actions' section" do
        within("[data-testid='left-nav']") do
          expect(page).not_to have_selector("[data-testid='left-nav-actions-h2']")
          expect(page).not_to have_link("Create Event")
          expect(page).not_to have_link("Create Person")
          expect(page).not_to have_link("Create Event Type")
        end
      end

      it "Does not show the 'Import & Export' section" do
        within("[data-testid='left-nav']") do
          expect(page).not_to have_selector("[data-testid='left-nav-import-export-h3']")
        end
      end
    end

    context "When 'Uno User' is signed in and visits the 'Events' index" do
      let(:uno) { create(:user) }

      before do
        sign_in_as(uno)
        visit events_path
      end

      it "Shows the left nav" do
        expect(page).to have_selector("[data-testid='left-nav']")
      end

      it "Shows the 'Views' section" do
        within("[data-testid='left-nav']") do
          expect(page).to have_selector("[data-testid='left-nav-views-h2']")
        end
      end

      it "Does not show the 'Actions' section" do
        within("[data-testid='left-nav']") do
          expect(page).not_to have_selector("[data-testid='left-nav-actions-h2']")
        end
      end

      it "Does not show the 'Import & Export' section" do
        within("[data-testid='left-nav']") do
          expect(page).not_to have_selector("[data-testid='left-nav-import-export-h3']")
        end
      end
    end

    context "When 'Charlie Content Creator' is signed in and visits the 'Events' index" do
      let(:charlie) { create(:user, :content_creator) }

      before do
        sign_in_as(charlie)
        visit events_path
      end

      it "Shows the 'Actions H2' header" do
        within("[data-testid='left-nav']") do
          expect(page).to have_selector("[data-testid='left-nav-actions-h2']")
        end
      end

      it "Shows the 'New' subgroup under Actions" do
        within("[data-testid='left-nav']") do
          expect(page).to have_selector("[data-testid='left-nav-new-h3']")
        end
      end

      it "Shows the 'Create Event' link" do
        within("[data-testid='left-nav']") do
          expect(page).to have_link("Create Event", href: new_event_path)
        end
      end

      it "Shows the 'Create Person' link" do
        within("[data-testid='left-nav']") do
          expect(page).to have_link("Create Person", href: new_person_path)
        end
      end

      it "Does not shows the Create Event Type link" do
        within("[data-testid='left-nav']") do
          expect(page).not_to have_link("Create Event Type", href: new_event_type_path)
        end
      end

      it "Shows the 'Import & Export' section" do
        within("[data-testid='left-nav']") do
          expect(page).to have_selector("[data-testid='left-nav-import-export-h3']")
          expect(page).to have_link("Import People And Events",   href: new_people_events_import_path)
          expect(page).to have_link("Download People And Events", href: people_events_exports_path)
        end
      end
    end

    context "When the 'Event Types' index is visited" do
      let(:uno) { create(:user) }

      before do
        sign_in_as(uno)
        visit event_types_path
      end

      it "Shows the left nav" do
        expect(page).to have_selector("[data-testid='left-nav']")
      end

      it "Shows the 'Views' section" do
        within("[data-testid='left-nav']") do
          expect(page).to have_selector("[data-testid='left-nav-views-h2']")
        end
      end
    end

    describe "Settings & Contacts" do
      let(:uno) { create(:user) }

      before { sign_in_as(uno) }

      context "When 'Uno User' visits the 'Settings' page" do
        before { visit settings_path }

        it "Shows the left nav with the 'Settings H2' header" do
          within("[data-testid='left-nav']") do
            expect(page).to have_selector("[data-testid='left-nav-settings-h2']")
          end
        end

        it "Shows the 'User Settings', 'Contact Management' and 'App Settings' group headers" do
          within("[data-testid='left-nav']") do
            expect(page).to have_selector("[data-testid='left-nav-user-settings-h3']")
            expect(page).to have_selector("[data-testid='left-nav-contact-management-h3']")
            expect(page).to have_selector("[data-testid='left-nav-app-settings-h3']")
          end
        end

        it "Shows the 'User Details' and 'Preferences' links under 'User Settings'" do
          within("[data-testid='left-nav']") do
            expect(page).to have_link("User Details", href: settings_path)
            expect(page).to have_link("Preferences", href: preferences_settings_path)
          end
        end

        it "Shows the 'Contacts' link under 'Contact Management'" do
          within("[data-testid='left-nav']") do
            expect(page).to have_link("Contacts", href: contacts_path)
          end
        end

        it "Shows the 'Chronicle Settings' and 'Occasions Settings' links under 'App Settings'" do
          within("[data-testid='left-nav']") do
            expect(page).to have_link("Chronicle Settings", href: chronicle_settings_path)
            expect(page).to have_link("Occasions Settings", href: occasions_settings_path)
          end
        end

        it "Does not show the Occasions 'Views' section" do
          within("[data-testid='left-nav']") do
            expect(page).not_to have_selector("[data-testid='left-nav-views-h2']")
          end
        end
      end

      context "When 'Uno User' visits the 'Contacts Management' page" do
        before { visit contacts_path }

        it "Shows the left nav with the 'Settings H2' header" do
          within("[data-testid='left-nav']") do
            expect(page).to have_selector("[data-testid='left-nav-settings-h2']")
          end
        end
      end

      context "When 'Uno User' clicks 'Contacts' from Settings" do
        it "Navigates to the 'Contacts Management' page" do
          visit settings_path
          within("[data-testid='left-nav']") { click_link "Contacts" }
          expect(page).to have_selector("h1.page-title", text: "Contacts Management")
        end
      end
    end

    describe "Chronicle" do
      context "When 'Gary Guest' visits the 'Chronicle' landing page" do
        before { visit chronicle_path }

        it "Shows the left nav" do
          expect(page).to have_selector("[data-testid='left-nav']")
        end

        it "Shows the 'Views' section with a 'Chronicle' link" do
          within("[data-testid='left-nav']") do
            expect(page).to have_selector("[data-testid='left-nav-views-h2']")
            expect(page).to have_link("Chronicle", href: chronicle_path)
          end
        end

        it "Does not show the Occasions 'Occasions' link" do
          within("[data-testid='left-nav']") do
            expect(page).not_to have_link("Occasions", href: event_tracker_path)
          end
        end

        it "Shows the Chronicle/Blog Posts/Reference Data subgroups but not 'My Blog Posts'" do
          within("[data-testid='left-nav']") do
            expect(page).to have_selector("[data-testid='left-nav-chronicle-h3']")
            expect(page).to have_selector("[data-testid='left-nav-posts-h3']", text: "Blog Posts")
            expect(page).to have_selector("[data-testid='left-nav-categories-h3']", text: "Reference Data")
            expect(page).not_to have_selector("[data-testid='left-nav-my-posts-h3']")
          end
        end

        it "Does not show the Actions or Exports sections" do
          within("[data-testid='left-nav']") do
            expect(page).not_to have_selector("[data-testid='left-nav-actions-h2']")
            expect(page).not_to have_selector("[data-testid='left-nav-exports-h2']")
          end
        end

        it "Shows the Documentation section with a How To group and User Guide link" do
          within("[data-testid='left-nav']") do
            expect(page).to have_selector("[data-testid='left-nav-documentation-h2']")
            expect(page).to have_selector("[data-testid='left-nav-how-to-h3']")
            expect(page).to have_link("User Guide", href: user_guide_path)
          end
        end

        it "Lists Chronicle's own guide pages once they exist, instead of the single fallback link" do
          chronicle_guide = create(:guide_page, title: "Chronicle Guide", app_section: "blog_posts")
          visit chronicle_path
          within("[data-testid='left-nav']") do
            expect(page).to have_link("Chronicle Guide", href: guide_page_path(chronicle_guide))
            expect(page).not_to have_link("User Guide", href: user_guide_path)
          end
        end
      end

      context "When 'Uno User' (app_user role) is signed in and visits Chronicle" do
        let(:uno) { create(:user, first_name: "Uno", last_name: "User") }

        before do
          sign_in_as(uno)
          visit chronicle_path
        end

        it "Shows 'My Blog Posts' with Published/Draft links pre-scoped to the current user" do
          within("[data-testid='left-nav']") do
            expect(page).to have_selector("[data-testid='left-nav-my-posts-h3']", text: "My Blog Posts")
            expect(page).to have_link("My Published Posts",
              href: filter_blog_posts_path(author_id: uno.id, published: "published"))
            expect(page).to have_link("My Draft Posts",
              href: filter_blog_posts_path(author_id: uno.id, published: "draft"))
          end
        end

        it "Still does not show the Actions or Exports sections" do
          within("[data-testid='left-nav']") do
            expect(page).not_to have_selector("[data-testid='left-nav-actions-h2']")
            expect(page).not_to have_selector("[data-testid='left-nav-exports-h2']")
          end
        end
      end

      context "When 'Charlie Content Creator' is signed in and visits Chronicle" do
        before do
          sign_in_as(create(:user, :content_creator))
          visit chronicle_path
        end

        it "Shows the Actions section with Create A Blog Post" do
          within("[data-testid='left-nav']") do
            expect(page).to have_selector("[data-testid='left-nav-actions-h2']")
            expect(page).to have_selector("[data-testid='left-nav-new-h3']")
            expect(page).to have_link("Create A Blog Post", href: new_blog_post_path)
          end
        end

        it "Shows the Import & Export section with Import and Download Blog Posts links" do
          within("[data-testid='left-nav']") do
            expect(page).to have_selector("[data-testid='left-nav-import-export-h3']")
            expect(page).to have_link("Import Blog Posts", href: new_blog_import_path)
            expect(page).to have_link("Download Blog Posts", href: blog_exports_path)
          end
        end

        it "Does not show admin-only actions" do
          within("[data-testid='left-nav']") do
            expect(page).not_to have_link("Create A Blog Category")
            expect(page).not_to have_link("Deleted Posts")
          end
        end
      end

      context "When 'Adam Admin' is signed in and visits Chronicle" do
        before do
          sign_in_as(create(:user, :admin))
          visit chronicle_path
        end

        it "Shows the admin-only Create A Blog Category and Deleted Posts links" do
          within("[data-testid='left-nav']") do
            expect(page).to have_link("Create A Blog Category", href: new_blog_category_path)
            expect(page).to have_link("Deleted Posts", href: deleted_blog_posts_path)
          end
        end

        # Snag #47: a link that fits no group sits loose under the Actions heading, before the New group.
        it "Places Deleted Posts loose under Actions, not under the New group" do
          body = find("[data-testid='left-nav-actions-h2']").find(:xpath, "following-sibling::div[contains(@class, 'left-nav-section__body')]")
          expect(body).to have_xpath("./a[.//span[text()='Deleted Posts']][not(preceding-sibling::h3)]")
        end
      end

      context "When 'Gary Guest' clicks 'My Published Posts'" do
        it "Is not reachable — the link doesn't exist for a guest" do
          visit chronicle_path
          within("[data-testid='left-nav']") do
            expect(page).not_to have_link("My Published Posts")
          end
        end
      end
    end

    describe "Cookbook" do
      context "When 'Gary Guest' visits the 'Cookbook' landing page" do
        before { visit cookbook_path }

        it "Shows the 'Views' section with a 'Cookbook' group and link" do
          within("[data-testid='left-nav']") do
            expect(page).to have_selector("[data-testid='left-nav-views-h2']")
            expect(page).to have_selector("[data-testid='left-nav-cookbook-h3']", text: "Cookbook")
            expect(page).to have_link("Cookbook", href: cookbook_path)
          end
        end

        it "Does not show the Actions section" do
          within("[data-testid='left-nav']") do
            expect(page).not_to have_selector("[data-testid='left-nav-actions-h2']")
          end
        end

        it "Shows the Documentation section with a How To group and User Guide link" do
          within("[data-testid='left-nav']") do
            expect(page).to have_selector("[data-testid='left-nav-documentation-h2']")
            expect(page).to have_selector("[data-testid='left-nav-how-to-h3']")
            expect(page).to have_link("User Guide", href: user_guide_path)
          end
        end

        it "Lists Cookbook's own guide pages once they exist, instead of the single fallback link" do
          cookbook_guide = create(:guide_page, title: "Cookbook Guide", app_section: "recipes")
          visit cookbook_path
          within("[data-testid='left-nav']") do
            expect(page).to have_link("Cookbook Guide", href: guide_page_path(cookbook_guide))
            expect(page).not_to have_link("User Guide", href: user_guide_path)
          end
        end

        it "Shows a 'Recipes' group with the Browse, Filter and Find By Ingredients links, but no 'My Recipes' group" do
          within("[data-testid='left-nav']") do
            expect(page).to have_selector("[data-testid='left-nav-recipes-h3']", text: "Recipes")
            expect(page).to have_link("Browse Recipes By Cuisine",   href: browse_by_cuisine_recipes_path)
            expect(page).to have_link("Browse Recipes By Food Type", href: browse_by_food_type_recipes_path)
            expect(page).to have_link("Filter Recipes",              href: filter_recipes_path)
            expect(page).to have_link("Find Recipes By Ingredients", href: find_by_ingredients_recipes_path)
            expect(page).not_to have_selector("[data-testid='left-nav-my-recipes-h3']")
          end
        end

        it "Shows a 'Reference Data' group linking Cuisines, Food Types and Languages" do
          within("[data-testid='left-nav']") do
            expect(page).to have_selector("[data-testid='left-nav-reference-data-h3']", text: "Reference Data")
            expect(page).to have_link("Cuisines",   href: cuisines_path)
            expect(page).to have_link("Food Types", href: food_types_path)
            expect(page).to have_link("Languages",  href: languages_path)
          end
        end
      end

      context "When 'Charlie Content Creator' visits the 'Cookbook' landing page" do
        before do
          sign_in_as(create(:user, :content_creator))
          visit cookbook_path
        end

        it "Shows a 'My Recipes' group with My Published and My Draft Recipes" do
          user = User.last
          within("[data-testid='left-nav']") do
            expect(page).to have_selector("[data-testid='left-nav-my-recipes-h3']", text: "My Recipes")
            expect(page).to have_link("My Published Recipes",
              href: filter_recipes_path(chef_id: user.id, published: "published"))
            expect(page).to have_link("My Draft Recipes",
              href: filter_recipes_path(chef_id: user.id, published: "draft"))
          end
        end

        it "Shows Actions › New with 'Write A Recipe' but not the admin-only Add links" do
          within("[data-testid='left-nav']") do
            expect(page).to have_selector("[data-testid='left-nav-actions-h2']")
            expect(page).to have_link("Write A Recipe", href: new_recipe_path)
            expect(page).not_to have_link("Add A Cuisine")
            expect(page).not_to have_link("Deleted Recipes")
          end
        end

        it "Shows Actions › Import & Export with 'Download Recipes' only" do
          within("[data-testid='left-nav']") do
            expect(page).to have_selector("[data-testid='left-nav-import-export-h3']", text: "Import & Export")
            expect(page).to have_link("Download Recipes", href: recipe_exports_path)
            expect(page).not_to have_link("Import Recipes")
          end
        end
      end

      context "When 'Adam Admin' visits the 'Cookbook' landing page" do
        before do
          sign_in_as(create(:user, :admin))
          visit cookbook_path
        end

        it "Shows Actions › New with the admin-only Add links" do
          within("[data-testid='left-nav']") do
            expect(page).to have_selector("[data-testid='left-nav-actions-h2']")
            expect(page).to have_selector("[data-testid='left-nav-new-h3']", text: "New")
            expect(page).to have_link("Write A Recipe",  href: new_recipe_path)
            expect(page).to have_link("Add A Cuisine",   href: new_cuisine_path)
            expect(page).to have_link("Add A Food Type", href: new_food_type_path)
            expect(page).to have_link("Add A Language",  href: new_language_path)
            expect(page).to have_link("Deleted Recipes", href: deleted_recipes_path)
          end
        end
      end
    end

    describe "Dossier" do
      it "Lists Dossier's own guide pages under How To, like the other apps" do
        guide = create(:guide_page, title: "Your Timeline", app_section: "dossier")
        visit dossier_path

        within("[data-testid='left-nav']") do
          expect(page).to have_link("Your Timeline", href: guide_page_path(guide))
          expect(page).not_to have_link("User Guide", href: user_guide_path)
        end
      end

      it "Falls back to the User Guide link while Dossier has no guide pages" do
        visit dossier_path
        within("[data-testid='left-nav']") { expect(page).to have_link("User Guide", href: user_guide_path) }
      end
    end

    describe "Docket" do
      it "Lists Docket's own guide pages under How To, like the other apps" do
        guide = create(:guide_page, title: "Your First List", app_section: "docket")
        visit docket_path

        within("[data-testid='left-nav']") do
          expect(page).to have_link("Your First List", href: guide_page_path(guide))
          expect(page).not_to have_link("User Guide", href: user_guide_path)
        end
      end

      it "Falls back to the User Guide link while Docket has no guide pages" do
        visit docket_path
        within("[data-testid='left-nav']") { expect(page).to have_link("User Guide", href: user_guide_path) }
      end
    end

    describe "Snag" do
      it "Lists Snag's own guide pages under How To, like the other apps" do
        guide = create(:guide_page, title: "Report Your First Snag", app_section: "snag")
        visit snag_path

        within("[data-testid='left-nav']") do
          expect(page).to have_link("Report Your First Snag", href: guide_page_path(guide))
          expect(page).not_to have_link("User Guide", href: user_guide_path)
        end
      end

      it "Falls back to the User Guide link while Snag has no guide pages" do
        visit snag_path
        within("[data-testid='left-nav']") { expect(page).to have_link("User Guide", href: user_guide_path) }
      end
    end

    describe "Guide Pages" do
      context "When 'Gary Guest' visits the guide pages index" do
        before { visit guide_pages_path }

        it "Shows the left nav" do
          expect(page).to have_selector("[data-testid='left-nav']")
        end

        it "Shows the 'Views' section with an 'All Guide Pages' link" do
          within("[data-testid='left-nav']") do
            expect(page).to have_selector("[data-testid='left-nav-user-guide-h3']")
            expect(page).to have_link("All Guide Pages", href: guide_pages_path)
          end
        end

        it "Does not show the 'Actions' section" do
          within("[data-testid='left-nav']") do
            expect(page).not_to have_selector("[data-testid='left-nav-actions-h2']")
          end
        end
      end

      context "When guide pages exist across multiple sections" do
        it "Shows a table of contents grouped by App Section, omitting empty sections" do
          core_page  = create(:guide_page, title: "Classification", app_section: "core")
          recipes_page = create(:guide_page, title: "Cookbook Overview", app_section: "recipes")
          visit guide_pages_path

          within("[data-testid='left-nav']") do
            expect(page).to have_selector("[data-testid='left-nav-guide-section-core-h3']", text: "Core")
            expect(page).to have_link("Classification", href: guide_page_path(core_page))
            expect(page).to have_selector("[data-testid='left-nav-guide-section-recipes-h3']", text: "Cookbook")
            expect(page).to have_link("Cookbook Overview", href: guide_page_path(recipes_page))
            expect(page).not_to have_selector("[data-testid='left-nav-guide-section-event-tracker-h3']")
            expect(page).not_to have_selector("[data-testid='left-nav-guide-section-blog-posts-h3']")
          end
        end
      end

      context "When 'Charlie Content Creator' visits the guide pages index" do
        it "Does not show the 'Actions' section — Guide Pages are admin-only" do
          sign_in_as create(:user, :content_creator)
          visit guide_pages_path
          within("[data-testid='left-nav']") do
            expect(page).not_to have_selector("[data-testid='left-nav-actions-h2']")
          end
        end
      end

      context "When 'Adam Admin' visits the guide pages index" do
        it "Shows the 'Actions' section with a 'Create Guide Page' link" do
          sign_in_as create(:user, :admin)
          visit guide_pages_path
          within("[data-testid='left-nav']") do
            expect(page).to have_selector("[data-testid='left-nav-actions-h2']")
            expect(page).to have_link("Create Guide Page", href: new_guide_page_path)
          end
        end
      end
    end
  end

  # 2) Alternative Paths ───────────────────────────────────────────────────────
  describe "Alternative Paths" do
    context "When 'Gary Guest' clicks the 'Occasions' link" do
      it "Navigates to the 'Occasions' stub page" do
        visit events_path
        within("[data-testid='left-nav']") { click_link "Occasions" }
        expect(page).to have_selector("h1.page-title", text: "Occasions")
      end
    end

    context "When 'Gary Guest' clicks the 'User Guide' link" do
      it "Navigates to the 'User Guide' stub page" do
        visit events_path
        within("[data-testid='left-nav']") { click_link "User Guide" }
        expect(page).to have_selector("h1.page-title", text: "User Guide")
      end
    end

    context "When 'Gary Guest' clicks 'Events By Day'" do
      it "Navigates to the 'Events By Day' page" do
        visit events_path
        within("[data-testid='left-nav']") { click_link "Events By Day" }
        expect(page).to have_selector("[data-testid='by-day-heading']")
      end
    end
  end

  # 3) Edge Cases ──────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    context "When 'Adam Administrator' is signed in" do
      let(:adam) { create(:user, :admin) }

      before do
        sign_in_as(adam)
        visit events_path
      end

      it "Shows the 'Actions' section" do
        within("[data-testid='left-nav']") do
          expect(page).to have_selector("[data-testid='left-nav-actions-h2']")
          expect(page).to have_link("Create Event Type", href: new_event_type_path)
        end
      end

      it "Shows the 'Import & Export' section" do
        within("[data-testid='left-nav']") do
          expect(page).to have_selector("[data-testid='left-nav-import-export-h3']")
        end
      end
    end

    context "When 'Sam System Admin' is signed in" do
      let(:sam) { create(:user, :system_admin) }

      before do
        sign_in_as(sam)
        visit events_path
      end

      it "Shows the 'Actions' section" do
        within("[data-testid='left-nav']") do
          expect(page).to have_selector("[data-testid='left-nav-actions-h2']")
        end
      end

      it "Shows the 'Import & Export' section" do
        within("[data-testid='left-nav']") do
          expect(page).to have_selector("[data-testid='left-nav-import-export-h3']")
        end
      end
    end
  end
end
