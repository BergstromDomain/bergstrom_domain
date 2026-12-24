# spec/features/layouts/top_nav_spec.rb
require "rails_helper"

RSpec.describe "Top Nav", type: :feature do
  let(:uno)     { create(:user) }
  let(:charlie) { create(:user, :content_creator) }
  let(:adam)    { create(:user, :admin) }
  let(:sam)     { create(:user, :system_admin) }

  shared_examples "Common nav links" do
    it "Shows the Mountain Stream logo as the 'Home' link" do
      expect(page).to have_css("a[aria-label='Home'][href='#{root_path}'] img[src*='mountain-stream'][alt='']")
    end

    it "Shows the 'Personal Apps' and 'Professional Apps' dropdown menus" do
      expect(page).to have_button("Personal Apps")
      expect(page).to have_button("Professional Apps")
    end

    it "No longer shows an 'Apps' dropdown menu" do
      expect(page).not_to have_button("Apps", exact: true)
      expect(page).not_to have_css("[data-testid='top-nav-apps']", visible: :all)
    end

    it "Shows the 'Info' dropdown menu" do
      expect(page).to have_button("Info")
    end

    it "Marks both app menus and the 'Info' dropdown, and their menus, for the User Guide's screenshots" do
      %w[top-nav-personal-apps top-nav-professional-apps top-nav-info].each do |testid|
        expect(page).to have_css("[data-testid='#{testid}'] [data-testid='#{testid}-menu']", visible: :all)
      end
    end

    it "Shows Chronicle, Cookbook, Docket, Occasions and Snag in the 'Personal Apps' menu, each with its tag line" do
      click_button "Personal Apps"
      within("[data-testid='top-nav-personal-apps-menu']") do
        expect(page).to have_link(href: chronicle_path, text: "Write, publish, and share blog posts.")
        expect(page).to have_link(href: cookbook_path, text: "Collect, cook, and share your favourite recipes.")
        expect(page).to have_link(href: docket_path, text: "Make to-do lists, share them, and see what's due.")
        expect(page).to have_link(href: event_tracker_path, text: "Track people, events, and the connections between them.")
        expect(page).to have_link(href: snag_path, text: "Report what's wrong with the site and follow it to a fix.")
      end
    end

    it "Shows Dossier in the 'Professional Apps' menu with its tag line" do
      click_button "Professional Apps"
      within("[data-testid='top-nav-professional-apps-menu']") do
        expect(page).to have_link(href: dossier_path, text: "Your whole career in one place, ready for any CV.")
      end
    end
  end

  def menu_item_texts(testid)
    all("[data-testid='#{testid}-menu'] .app-menu__name", visible: :all).map { |name| name.text(:all) }
  end

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    context "When viewing as 'Gary Guest'" do
      before { visit root_path }

      include_examples "Common nav links"

      it "Shows each app's name in bold and its tag line in italics, in both app menus" do
        { "personal" => AppCatalog.personal, "professional" => AppCatalog.professional }.each do |category, apps|
          within("[data-testid='top-nav-#{category}-apps-menu']") do
            apps.each do |app|
              path = public_send(app.path_helper)
              expect(page).to have_css("a[href='#{path}'] strong.app-menu__name", text: app.brand, visible: :all)
              expect(page).to have_css("a[href='#{path}'] em.app-menu__tagline", text: app.tagline, visible: :all)
            end
          end
        end
      end

      it "Lists the 'Personal Apps' in brand order: 'Chronicle', 'Cookbook', 'Docket', 'Occasions', 'Snag'" do
        expect(menu_item_texts("top-nav-personal-apps")).to eq(%w[Chronicle Cookbook Docket Occasions Snag])
      end

      it "Shows 'About' link in the 'Info' dropdown menu" do
        click_button "Info"
        expect(page).to have_link("About", href: about_path)
      end

      it "Shows 'Contact' link in 'Info' dropdown menu" do
        click_button "Info"
        expect(page).to have_link("Contact", href: contact_path)
      end

      it "Shows 'User Guide' link in 'Info' dropdown menu" do
        click_button "Info"
        expect(page).to have_link("User Guide", href: guide_pages_path)
      end

      it "Does not show the 'System Admin' dropdown menu" do
        expect(page).not_to have_button("System Admin")
      end

      it "Shows the 'Sign In' button" do
        expect(page).to have_link("Sign In", href: new_session_path)
      end

      it "Does not show 'User Thumbnail' dropdown menu" do
        expect(page).not_to have_selector("[data-testid='user-thumbnail-button']")
      end

      it "Does not show 'Sign Out' link in the 'User Thumbnail' dropdown menu" do
        expect(page).not_to have_button("Sign Out")
      end

      it "Does not show 'User Settings' link in the 'User Thumbnail' dropdown menu" do
        expect(page).not_to have_button("User Settings")
      end
    end

    context "When viewing as 'Uno User'" do
      before do
        sign_in_as(uno)
        visit root_path
      end

      include_examples "Common nav links"

      it "Shows 'About' link in the 'Info' dropdown menu" do
        click_button "Info"
        expect(page).to have_link("About", href: about_path)
      end

      it "Shows 'Contact' link in 'Info' dropdown menu" do
        click_button "Info"
        expect(page).to have_link("Contact", href: contact_path)
      end

      it "Shows 'User Guide' link in 'Info' dropdown menu" do
        click_button "Info"
        expect(page).to have_link("User Guide", href: guide_pages_path)
      end

      it "Does not show the 'System Admin' dropdown menu" do
        expect(page).not_to have_button("System Admin")
      end

      it "Does not show the 'Sign In' button" do
        expect(page).not_to have_link("Sign In", href: new_session_path)
      end

      it "Shows 'User Thumbnail' dropdown menu" do
        expect(page).to have_selector("[data-testid='user-thumbnail-button']")
      end

      it "Shows 'Sign Out' link in the 'User Thumbnail' dropdown menu" do
        expect(page).to have_button("Sign Out")
      end

      it "Shows 'User Settings' link in the 'User Thumbnail' dropdown menu" do
        expect(page).to have_link("User Settings")
      end

      it "Marks the 'User Thumbnail' dropdown's menu for the User Guide's screenshots" do
        expect(page).to have_css("[data-testid='user-thumbnail-dropdown'] [data-testid='user-thumbnail-dropdown-menu']", visible: :all)
      end
    end

    context "When viewing as 'Charlie Content Creator'" do
      before do
        sign_in_as(charlie)
        visit root_path
      end

      include_examples "Common nav links"

      it "Shows 'About' link in the 'Info' dropdown menu" do
        click_button "Info"
        expect(page).to have_link("About", href: about_path)
      end

      it "Shows 'Contact' link in 'Info' dropdown menu" do
        click_button "Info"
        expect(page).to have_link("Contact", href: contact_path)
      end

      it "Shows 'User Guide' link in 'Info' dropdown menu" do
        click_button "Info"
        expect(page).to have_link("User Guide", href: guide_pages_path)
      end

      it "Does not show the 'System Admin' dropdown menu" do
        expect(page).not_to have_button("System Admin")
      end

      it "Does not show the 'Sign In' button" do
        expect(page).not_to have_link("Sign In", href: new_session_path)
      end

      it "Shows 'User Thumbnail' dropdown menu" do
        expect(page).to have_selector("[data-testid='user-thumbnail-button']")
      end

      it "Shows 'Sign Out' link in the 'User Thumbnail' dropdown menu" do
        expect(page).to have_button("Sign Out")
      end

      it "Shows 'User Settings' link in the 'User Thumbnail' dropdown menu" do
        expect(page).to have_link("User Settings")
      end
    end

    context "When viewing as 'Adam Admin'" do
      before do
        sign_in_as(adam)
        visit root_path
      end

      include_examples "Common nav links"

      it "Shows 'About' link in the 'Info' dropdown menu" do
        click_button "Info"
        expect(page).to have_link("About", href: about_path)
      end

      it "Shows 'Contact' link in 'Info' dropdown menu" do
        click_button "Info"
        expect(page).to have_link("Contact", href: contact_path)
      end

      it "Shows 'User Guide' link in 'Info' dropdown menu" do
        click_button "Info"
        expect(page).to have_link("User Guide", href: guide_pages_path)
      end

      it "Does not show the 'System Admin' dropdown menu" do
        expect(page).not_to have_button("System Admin")
      end

      it "Does not show the 'Sign In' button" do
        expect(page).not_to have_link("Sign In", href: new_session_path)
      end

      it "Shows 'User Thumbnail' dropdown menu" do
        expect(page).to have_selector("[data-testid='user-thumbnail-button']")
      end

      it "Shows 'Sign Out' link in the 'User Thumbnail' dropdown menu" do
        expect(page).to have_button("Sign Out")
      end

      it "Shows 'User Settings' link in the 'User Thumbnail' dropdown menu" do
        expect(page).to have_link("User Settings")
      end
    end

    context "When viewing as 'Sam SysAdmin'" do
      before do
        sign_in_as(sam)
        visit root_path
      end

      include_examples "Common nav links"

      it "Shows 'About' link in the 'Info' dropdown menu" do
        click_button "Info"
        expect(page).to have_link("About", href: about_path)
      end

      it "Shows 'Contact' link in 'Info' dropdown menu" do
        click_button "Info"
        expect(page).to have_link("Contact", href: contact_path)
      end

      it "Shows 'User Guide' link in 'Info' dropdown menu" do
        click_button "Info"
        expect(page).to have_link("User Guide", href: guide_pages_path)
      end

      it "Shows the 'System Admin' dropdown menu" do
        expect(page).to have_button("System Admin")
      end

      it "Marks the 'System Admin' dropdown and its menu for the User Guide's screenshots" do
        expect(page).to have_css("[data-testid='top-nav-system-admin'] [data-testid='top-nav-system-admin-menu']", visible: :all)
      end

      it "Shows 'User Management' link in 'System Admin' dropdown menu" do
        click_button "System Admin"
        expect(page).to have_link("User Management", href: system_admin_users_path)
      end

      it "Shows 'Background Jobs' link in 'System Admin' dropdown menu, to the failed and pending jobs" do
        click_button "System Admin"
        expect(page).to have_link("Background Jobs", href: mission_control_jobs_path)
      end

      it "Shows 'App Management' in 'System Admin' dropdown menu" do
        click_button "System Admin"
        expect(page).to have_text("App Management")
      end

      it "Does not show the 'Sign In' button" do
        expect(page).not_to have_link("Sign In", href: new_session_path)
      end

      it "Shows 'User Thumbnail' dropdown menu" do
        expect(page).to have_selector("[data-testid='user-thumbnail-button']")
      end

      it "Shows 'Sign Out' link in the 'User Thumbnail' dropdown menu" do
        expect(page).to have_button("Sign Out")
      end

      it "Shows 'User Settings' link in the 'User Thumbnail' dropdown menu" do
        expect(page).to have_link("User Settings")
      end
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    before { visit root_path }

    it "Has no plain 'Home' text link left" do
      expect(page).not_to have_css("a", exact_text: "Home")
    end

    it "Doesn't list Dossier under 'Personal Apps'" do
      within("[data-testid='top-nav-personal-apps-menu']", visible: :all) do
        expect(page).not_to have_link(href: dossier_path, visible: :all)
      end
    end

    it "Doesn't list Chronicle, Cookbook or Occasions under 'Professional Apps'" do
      within("[data-testid='top-nav-professional-apps-menu']", visible: :all) do
        [ chronicle_path, cookbook_path, event_tracker_path ].each do |path|
          expect(page).not_to have_link(href: path, visible: :all)
        end
      end
    end
  end

  # 3) Alternative Paths ───────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Takes 'Charlie Content Creator' home from inside an app with the logo" do
      sign_in_as(charlie)
      visit cookbook_path
      find("a[aria-label='Home']").click
      expect(page).to have_current_path(root_path)
    end

    it "Shows 'Uno User' the same logo on a Dossier (Professional) page" do
      sign_in_as(uno)
      visit dossier_path
      expect(page).to have_css("body[data-theme='professional']")
      expect(page).to have_css("a[aria-label='Home'][href='#{root_path}'] img[src*='mountain-stream']")
    end

    it "Shows 'Charlie Content Creator' the same two menus from inside an app" do
      sign_in_as(charlie)
      [ dossier_path, cookbook_path ].each do |path|
        visit path
        expect(menu_item_texts("top-nav-personal-apps")).to eq(%w[Chronicle Cookbook Docket Occasions Snag])
        expect(menu_item_texts("top-nav-professional-apps")).to eq(%w[Dossier])
      end
    end

    it "Still shows 'Sam SysAdmin' the 'System Admin' menu next to the two app menus" do
      sign_in_as(sam)
      visit root_path
      [ "Personal Apps", "Professional Apps", "Info", "System Admin" ].each do |label|
        expect(page).to have_button(label)
      end
    end

    context "When 'Charlie Content Creator' signs out" do
      before do
        sign_in_as(charlie)
        visit root_path
      end

      it "Signs the user out and redirects to root" do
        find("[data-testid='user-thumbnail-button']").click
        click_button "Sign Out"
        expect(page).to have_current_path(root_path)
        expect(page).to have_link("Sign In")
      end
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    before { visit root_path }

    it "Shows 'Professional Apps' as a dropdown although it has one app" do
      expect(page).to have_button("Professional Apps")
      expect(menu_item_texts("top-nav-professional-apps")).to eq(%w[Dossier])
    end

    it "Makes each menu item one link holding both the name and the tag line" do
      within("[data-testid='top-nav-personal-apps-menu']", visible: :all) do
        links = all("a[href='#{cookbook_path}']", visible: :all)
        expect(links.size).to eq(1)
        expect(links.first.text(:all).squish).to eq("Cookbook Collect, cook, and share your favourite recipes.")
      end
    end
  end
end
