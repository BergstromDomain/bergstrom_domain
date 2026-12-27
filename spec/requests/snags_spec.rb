# spec/requests/snags_spec.rb
require "rails_helper"

RSpec.describe "Snags", type: :request do
  let(:uno)     { create(:user) }
  let(:ulrika)  { create(:user) }
  let(:charlie) { create(:user, :content_creator) }
  let(:adam)    { create(:user, :admin) }
  let(:sam)     { create(:user, :system_admin) }

  def count_line(body)
    Nokogiri::HTML(body).at_css("[data-testid='snag-count']")&.text&.strip
  end

  def summaries_in_order(body)
    Nokogiri::HTML(body).css("[data-testid='all-snag-summary']").map { |link| link.text.strip }
  end

  let(:snag_params) do
    { snag: { summary: "The Save button does nothing", description: "<div>I clicked Save.</div>",
              app: "recipes", kind: "bug" } }
  end

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Loads Trix's stylesheet on the Report and Edit forms, so the Description box looks like a box" do
      sign_in_as(uno)

      get new_snag_snag_path
      expect(Nokogiri::HTML(response.body).at_css("link[rel='stylesheet'][href*='actiontext']")).to be_present

      get edit_snag_snag_path(create(:snag, user: uno))
      expect(Nokogiri::HTML(response.body).at_css("link[rel='stylesheet'][href*='actiontext']")).to be_present
    end

    it "Saves the page a snag was reported from" do
      sign_in_as(uno)
      expect { post snag_snags_path, params: { snag: snag_params[:snag].merge(page_url: "/recipes/pasta") } }
        .to change(Snag, :count).by(1)

      expect(response).to redirect_to(snag_snag_path(Snag.last))
      expect(Snag.last.page_url).to eq("/recipes/pasta")
    end

    it "Opens the report form from a page with its app chosen and the page named" do
      sign_in_as(uno)
      get new_snag_snag_path(from: "/recipes/pasta")

      page = Nokogiri::HTML(response.body)
      expect(page.at_css("select[name='snag[app]'] option[selected]")["value"]).to eq("recipes")
      expect(page.at_css("input[type='hidden'][name='snag[page_url]']")["value"]).to eq("/recipes/pasta")
      expect(page.at_css("[data-testid='snag-reported-from']").text).to include("/recipes/pasta")
    end

    it "Creates Uno's snag and redirects to it with a toast" do
      sign_in_as(uno)
      expect { post snag_snags_path, params: snag_params }.to change(Snag, :count).by(1)

      snag = Snag.last
      expect(response).to redirect_to(snag_snag_path(snag))
      expect(flash[:success]).to eq("Snag ##{snag.id} has been successfully reported")
      expect(snag).to have_attributes(user: uno, status: "new", priority: "medium", source: "user")
    end

    it "Keeps a screenshot pasted into the Description and shows it" do
      sign_in_as(uno)
      blob = ActiveStorage::Blob.create_and_upload!(
        io: file_fixture("test_image.png").open, filename: "screenshot.png", content_type: "image/png"
      )
      description = %(<div>See this:</div><action-text-attachment sgid="#{blob.attachable_sgid}"></action-text-attachment>)
      post snag_snags_path, params: { snag: snag_params[:snag].merge(description: description) }

      snag = Snag.last
      expect(snag.description.body.attachables).to contain_exactly(blob)
      get snag_snag_path(snag)
      expect(response.body).to include("screenshot.png")
      expect(response.body).to match(/<img[^>]+src="[^"]+"/)
    end
    context "when the reporter edits their snag (Block 2)" do
      it "Updates the four fields the reporter may change, and redirects to the snag with a toast" do
        snag = create(:snag, user: uno)
        sign_in_as(uno)
        patch snag_snag_path(snag), params: { snag: { summary: "Save fails on every recipe",
                                                       description: "<div>Still broken today.</div>",
                                                       app: "dossier", kind: "other" } }

        expect(response).to redirect_to(snag_snag_path(snag))
        expect(flash[:success]).to eq("Snag ##{snag.id} has been successfully updated")
        expect(snag.reload).to have_attributes(summary: "Save fails on every recipe", app: "dossier", kind: "other")
        expect(snag.description.to_plain_text).to eq("Still broken today.")
      end
    end

    context "when an admin uses All Snags or the admin fields (Block 3)" do
      it "Sorts by Priority, Critical first, and back" do
        create(:snag, summary: "Low one", priority: :low)
        create(:snag, summary: "Critical one", priority: :critical)
        create(:snag, summary: "Medium one", priority: :medium)
        sign_in_as(adam)

        get snag_snags_path(sort: "priority", direction: "asc")
        expect(summaries_in_order(response.body)).to eq([ "Critical one", "Medium one", "Low one" ])
        get snag_snags_path(sort: "priority", direction: "desc")
        expect(summaries_in_order(response.body)).to eq([ "Low one", "Medium one", "Critical one" ])
      end

      it "Saves the admin fields, keeping the Reporter" do
        snag = create(:snag, user: uno)
        sign_in_as(sam)
        patch snag_snag_path(snag), params: { snag: { status: "done", priority: "low", fixed_in: "#183" } }

        expect(response).to redirect_to(snag_snag_path(snag))
        expect(flash[:success]).to eq("Snag ##{snag.id} has been successfully updated")
        expect(snag.reload).to have_attributes(status: "done", priority: "low", fixed_in: "#183", user: uno)
      end
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Shows page 1 for a page that isn't a positive number" do
      create_list(:snag, 30, user: uno)
      sign_in_as(adam)
      %w[abc 0 -3].each do |bad|
        get snag_snags_path(page: bad)
        expect(response).to have_http_status(:ok)
        expect(summaries_in_order(response.body).size).to eq(25)
        expect(count_line(response.body)).to eq("Showing 1–25 of 30 open snags")
      end
    end

    it "Never counts or pages other people's snags in My Snags" do
      create_list(:snag, 30, user: ulrika)
      create_list(:snag, 2, user: uno)
      sign_in_as(uno)
      get mine_snag_snags_path
      expect(count_line(response.body)).to eq("2 snags")
      expect(Nokogiri::HTML(response.body).css("[data-testid='my-snag-row']").size).to eq(2)
      expect(response.body).not_to include("snag-pages")
    end

    it "Saves the snag but drops a Page that isn't a path on this site" do
      sign_in_as(uno)

      expect { post snag_snags_path, params: { snag: snag_params[:snag].merge(page_url: "https://evil.example/x") } }
        .to change(Snag, :count).by(1)
      expect(Snag.last.page_url).to be_nil
    end

    context "when a Page is sent with an edit" do
      let(:unos_snag) { create(:snag, user: uno, page_url: "/recipes/pasta") }

      it "Never changes it for the reporter" do
        sign_in_as(uno)
        patch snag_snag_path(unos_snag), params: { snag: { summary: "Still broken", page_url: "/dossier" } }

        expect(unos_snag.reload).to have_attributes(summary: "Still broken", page_url: "/recipes/pasta")
      end

      it "Never changes it for an admin" do
        sign_in_as(adam)
        patch snag_snag_path(unos_snag), params: { snag: { summary: "Still broken", page_url: "/dossier" } }

        expect(unos_snag.reload).to have_attributes(summary: "Still broken", page_url: "/recipes/pasta")
      end
    end

    it "Ignores a starting page that isn't a path on this site" do
      sign_in_as(uno)
      get new_snag_snag_path(from: "https://evil.example/recipes/x")

      page = Nokogiri::HTML(response.body)
      expect(page.at_css("[data-testid='snag-reported-from']")).to be_nil
      expect(page.at_css("input[type='hidden'][name='snag[page_url]']")["value"].to_s).to be_empty
      expect(page.at_css("select[name='snag[app]'] option[selected]")).to be_nil
    end

    it "Sends Gary to sign in from the New page" do
      get new_snag_snag_path
      expect(response).to redirect_to(new_session_path)
    end

    it "Doesn't create a snag for Gary" do
      expect { post snag_snags_path, params: snag_params }.not_to change(Snag, :count)
      expect(response).to redirect_to(new_session_path)
    end

    it "Ignores a forged Status, Priority, Reporter, Source and Fixed In on create" do
      sign_in_as(uno)
      forged = snag_params[:snag].merge(status: "done", priority: "critical", user_id: ulrika.id,
                                        source: "claude_code", fixed_in: "#1")
      post snag_snags_path, params: { snag: forged }

      expect(Snag.last).to have_attributes(status: "new", priority: "medium", user: uno, source: "user", fixed_in: nil)
    end

    it "Refuses a user whose Snag AppPermission revokes create" do
      create(:app_permission, user: uno, app_name: "snag", can_create: false)
      sign_in_as(uno)

      get new_snag_snag_path
      expect(response).to redirect_to(snag_path)
      expect(flash[:alert]).to eq("Not authorised.")

      expect { post snag_snags_path, params: snag_params }.not_to change(Snag, :count)
      expect(response).to redirect_to(snag_path)
      expect(flash[:alert]).to eq("Not authorised.")
    end

    # Snag #99: the admin fields are for edits; the server ignores them on create, and the form leaves them out.
    it "Leaves Status, Priority and Fixed In off Adam's Report A Snag form" do
      sign_in_as(adam)
      get new_snag_snag_path
      form = Nokogiri::HTML(response.body).at_css("[data-testid='snag-form']")
      expect(form).to be_present
      expect(form.css("[name='snag[status]'], [name='snag[priority]'], [name='snag[fixed_in]']")).to be_empty
    end

    it "Hides another user's snag (404)" do
      snag = create(:snag, user: uno)
      sign_in_as(ulrika)
      get snag_snag_path(snag)
      expect(response).to have_http_status(:not_found)
    end

    it "Hides Uno's snag from a content creator too (404)" do
      snag = create(:snag, user: uno)
      sign_in_as(charlie)
      get snag_snag_path(snag)
      expect(response).to have_http_status(:not_found)
    end

    it "Sends Gary to sign in from a snag's page" do
      snag = create(:snag, user: uno)
      get snag_snag_path(snag)
      expect(response).to redirect_to(new_session_path)
    end

    it "Re-renders the form with the errors when the Summary is missing" do
      sign_in_as(uno)
      post snag_snags_path, params: { snag: snag_params[:snag].merge(summary: "") }
      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.body).to include("Summary can&#39;t be blank")
    end
    context "when it's My Snags or an edit (Block 2)" do
      let(:snag) { create(:snag, user: uno) }
      let(:edit_params) { { snag: { summary: "Changed by someone else" } } }

      it "Sends Gary to sign in from My Snags" do
        get mine_snag_snags_path
        expect(response).to redirect_to(new_session_path)
      end

      it "Sends Gary to sign in from Edit, and doesn't update" do
        get edit_snag_snag_path(snag)
        expect(response).to redirect_to(new_session_path)

        patch snag_snag_path(snag), params: edit_params
        expect(response).to redirect_to(new_session_path)
        expect(snag.reload.summary).to eq("The Save button does nothing")
      end

      it "Hides another user's snag from Edit and Update (404)" do
        sign_in_as(ulrika)
        get edit_snag_snag_path(snag)
        expect(response).to have_http_status(:not_found)

        patch snag_snag_path(snag), params: edit_params
        expect(response).to have_http_status(:not_found)
        expect(snag.reload.summary).to eq("The Save button does nothing")
      end

      it "Hides another user's snag from a content creator's Edit and Update too (404)" do
        sign_in_as(charlie)
        get edit_snag_snag_path(snag)
        expect(response).to have_http_status(:not_found)

        patch snag_snag_path(snag), params: edit_params
        expect(response).to have_http_status(:not_found)
        expect(snag.reload.summary).to eq("The Save button does nothing")
      end

      it "Refuses a content creator's edit of their own snag once it's Blocked" do
        own = create(:snag, user: charlie, status: :blocked)
        sign_in_as(charlie)
        get edit_snag_snag_path(own)
        expect(response).to redirect_to(snag_snag_path(own))

        patch snag_snag_path(own), params: edit_params
        expect(response).to redirect_to(snag_snag_path(own))
        expect(flash[:alert]).to eq("You can change a snag only while it's New.")
        expect(own.reload.summary).to eq("The Save button does nothing")
      end

      it "Refuses an unknown Type with the form and an error, not a crash" do
        sign_in_as(uno)
        patch snag_snag_path(snag), params: { snag: { kind: "urgent" } }
        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.body).to include("Type is not included in the list")
        expect(snag.reload.kind).to eq("bug")
      end

      it "Refuses the reporter's Edit page once the snag is In Progress" do
        snag.update!(status: :in_progress)
        sign_in_as(uno)
        get edit_snag_snag_path(snag)
        expect(response).to redirect_to(snag_snag_path(snag))
        expect(flash[:alert]).to eq("You can change a snag only while it's New.")
      end

      it "Refuses the reporter's update once the snag is In Progress (a form opened while it was New)" do
        snag.update!(status: :in_progress)
        sign_in_as(uno)
        patch snag_snag_path(snag), params: edit_params
        expect(response).to redirect_to(snag_snag_path(snag))
        expect(flash[:alert]).to eq("You can change a snag only while it's New.")
        expect(snag.reload.summary).to eq("The Save button does nothing")
      end

      it "Refuses an edit with a blank Summary or Description, keeping the form" do
        sign_in_as(uno)
        { summary: "Summary can&#39;t be blank", description: "Description can&#39;t be blank" }.each do |field, message|
          patch snag_snag_path(snag), params: { snag: { field => "" } }
          expect(response).to have_http_status(:unprocessable_entity)
          expect(response.body).to include(message).and include("Update Snag")
        end
        expect(snag.reload.summary).to eq("The Save button does nothing")
        expect(snag.description.to_plain_text).to eq("I clicked Save on a recipe and nothing happened.")
      end

      it "Ignores a forged Status, Priority, Reporter, Source and Fixed In on update" do
        sign_in_as(uno)
        patch snag_snag_path(snag), params: { snag: { summary: "Only this changes", status: "done", priority: "critical",
                                                      user_id: ulrika.id, source: "claude_code", fixed_in: "#1" } }
        expect(snag.reload).to have_attributes(summary: "Only this changes", status: "new", priority: "medium",
                                               user: uno, source: "user", fixed_in: nil)
      end
    end

    context "when it's All Snags or the admin fields (Block 3)" do
      let(:snag) { create(:snag, user: uno) }

      it "Sends Gary to sign in from All Snags" do
        get snag_snags_path
        expect(response).to redirect_to(new_session_path)
      end

      it "Refuses All Snags to an app user" do
        sign_in_as(uno)
        get snag_snags_path
        expect(response).to redirect_to(mine_snag_snags_path)
        expect(flash[:alert]).to eq("Not authorised.")
      end

      it "Refuses All Snags to a content creator" do
        sign_in_as(charlie)
        get snag_snags_path
        expect(response).to redirect_to(mine_snag_snags_path)
        expect(flash[:alert]).to eq("Not authorised.")
      end

      it "Ignores Status, Priority and Fixed In sent by the reporter" do
        sign_in_as(uno)
        patch snag_snag_path(snag), params: { snag: { summary: "Reporter's new summary", status: "done",
                                                      priority: "critical", fixed_in: "#1" } }
        expect(snag.reload).to have_attributes(summary: "Reporter's new summary", status: "new",
                                               priority: "medium", fixed_in: nil)
      end

      it "Doesn't show the reporter the Status, Priority or Fixed In fields" do
        sign_in_as(uno)
        get edit_snag_snag_path(snag)
        html = Nokogiri::HTML(response.body)
        expect(html.at_css("input[name='snag[summary]']")).to be_present
        %w[status priority fixed_in].each do |field|
          expect(html.at_css("[name='snag[#{field}]']")).to be_nil, field
        end
      end

      it "Refuses an unknown Status from the admin form, with the form again" do
        sign_in_as(adam)
        patch snag_snag_path(snag), params: { snag: { status: "urgent" } }
        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.body).to include("Status is not included in the list")
        expect(snag.reload.status).to eq("new")
      end

      it "Refuses an unknown Priority from the admin form, with the form again" do
        sign_in_as(adam)
        patch snag_snag_path(snag), params: { snag: { priority: "urgent" } }
        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.body).to include("Priority is not included in the list")
        expect(snag.reload.priority).to eq("medium")
      end

      it "Refuses a Fixed In over 100 characters from the admin form, marking the field" do
        sign_in_as(adam)
        patch snag_snag_path(snag), params: { snag: { fixed_in: "a" * 101 } }
        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.body).to include("Fixed in is too long")
        expect(Nokogiri::HTML(response.body).at_css("input[name='snag[fixed_in]']")["class"]).to include("form-control--error")
        expect(snag.reload.fixed_in).to be_nil
      end

      it "Ignores Status, Priority and Fixed In when an admin reports a new snag" do
        sign_in_as(adam)
        post snag_snags_path, params: { snag: snag_params[:snag].merge(status: "done", priority: "critical", fixed_in: "#1") }
        expect(Snag.last).to have_attributes(user: adam, status: "new", priority: "medium", fixed_in: nil)
      end

      it "Ignores Status, Priority and Fixed In sent by a content creator on their own snag" do
        own = create(:snag, user: charlie)
        sign_in_as(charlie)
        patch snag_snag_path(own), params: { snag: { summary: "Charlie's new summary", status: "done",
                                                     priority: "critical", fixed_in: "#1" } }
        expect(own.reload).to have_attributes(summary: "Charlie's new summary", status: "new",
                                              priority: "medium", fixed_in: nil)
      end

      it "Ignores a Reporter filter for someone who has reported nothing, rather than showing an empty list" do
        create(:snag, summary: "An open snag")
        sign_in_as(adam)
        get snag_snags_path(user_id: ulrika.id)
        expect(summaries_in_order(response.body)).to eq([ "An open snag" ])
      end

      it "Never changes the Reporter or the Reported date from the admin form" do
        reported_at = snag.created_at
        sign_in_as(adam)
        patch snag_snag_path(snag), params: { snag: { summary: "Admin edit", user_id: ulrika.id, created_at: 1.year.ago } }
        expect(snag.reload).to have_attributes(summary: "Admin edit", user: uno)
        expect(snag.created_at).to be_within(1.second).of(reported_at)
      end
    end
  end

  # 3) Alternative Paths ──────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Opens the form from the left nav with no page and nothing chosen for the App" do
      sign_in_as(uno)
      get new_snag_snag_path

      page = Nokogiri::HTML(response.body)
      expect(page.at_css("[data-testid='snag-reported-from']")).to be_nil
      expect(page.at_css("select[name='snag[app]'] option[selected]")).to be_nil
    end

    it "Keeps the reporter's own App choice over the page's" do
      sign_in_as(uno)
      post snag_snags_path, params: { snag: snag_params[:snag].merge(page_url: "/recipes/pasta", app: "dossier") }

      expect(Snag.last).to have_attributes(app: "dossier", page_url: "/recipes/pasta")
    end

    it "Keeps the page and the App when the form comes back with an error" do
      sign_in_as(uno)
      post snag_snags_path, params: { snag: snag_params[:snag].merge(summary: "", page_url: "/recipes/pasta") }

      expect(response).to have_http_status(:unprocessable_entity)
      page = Nokogiri::HTML(response.body)
      expect(page.at_css("[data-testid='snag-reported-from']").text).to include("/recipes/pasta")
      expect(page.at_css("input[type='hidden'][name='snag[page_url]']")["value"]).to eq("/recipes/pasta")
      expect(page.at_css("select[name='snag[app]'] option[selected]")["value"]).to eq("recipes")
    end

    it "Reports a New Feature about Core" do
      sign_in_as(uno)
      post snag_snags_path, params: { snag: snag_params[:snag].merge(app: "core", kind: "new_feature") }
      follow_redirect!
      expect(response.body).to include("Core").and include("New Feature")
    end

    it "Lets an admin and a system admin report, as themselves" do
      [ adam, sam ].each do |user|
        sign_in_as(user)
        expect { post snag_snags_path, params: snag_params }.to change(Snag, :count).by(1)
        expect(Snag.last.user).to eq(user)
        expect(response).to redirect_to(snag_snag_path(Snag.last))
      end
    end

    it "Shows an admin and a system admin someone else's snag with its Priority" do
      snag = create(:snag, user: uno)
      [ adam, sam ].each do |user|
        sign_in_as(user)
        get snag_snag_path(snag)
        expect(response).to have_http_status(:ok)
        expect(response.body).to include("Priority").and include("Medium")
      end
    end

    it "Lets a content creator report too" do
      sign_in_as(charlie)
      expect { post snag_snags_path, params: snag_params }.to change(Snag, :count).by(1)
      expect(Snag.last.user).to eq(charlie)
      expect(response).to redirect_to(snag_snag_path(Snag.last))
    end

    it "Refuses a content creator and an admin whose Snag AppPermission revokes create" do
      [ charlie, adam ].each do |user|
        create(:app_permission, user: user, app_name: "snag", can_create: false)
        sign_in_as(user)
        get new_snag_snag_path
        expect(response).to redirect_to(snag_path)
        expect { post snag_snags_path, params: snag_params }.not_to change(Snag, :count)
      end
    end

    it "Lets Sam report even with a revoking Snag AppPermission" do
      create(:app_permission, user: sam, app_name: "snag", can_create: false)
      sign_in_as(sam)
      expect { post snag_snags_path, params: snag_params }.to change(Snag, :count).by(1)
    end

    context "when an admin edits, or the reporter moves the snag (Block 2)" do
      let(:snag) { create(:snag, user: uno) }

      it "Lets an admin edit someone else's New snag, keeping Uno as the Reporter" do
        sign_in_as(adam)
        patch snag_snag_path(snag), params: { snag: { summary: "Edited by an admin" } }
        expect(response).to redirect_to(snag_snag_path(snag))
        expect(snag.reload).to have_attributes(summary: "Edited by an admin", user: uno)
      end

      it "Lets a system admin edit someone else's New snag, keeping Uno as the Reporter" do
        sign_in_as(sam)
        patch snag_snag_path(snag), params: { snag: { summary: "Edited by a system admin" } }
        expect(response).to redirect_to(snag_snag_path(snag))
        expect(snag.reload).to have_attributes(summary: "Edited by a system admin", user: uno)
      end

      it "Lets an admin edit a snag that is In Progress" do
        snag.update!(status: :in_progress)
        sign_in_as(adam)
        get edit_snag_snag_path(snag)
        expect(response).to have_http_status(:ok)

        patch snag_snag_path(snag), params: { snag: { summary: "Admin tidied the summary" } }
        expect(response).to redirect_to(snag_snag_path(snag))
        expect(flash[:success]).to eq("Snag ##{snag.id} has been successfully updated")
        expect(snag.reload).to have_attributes(summary: "Admin tidied the summary", status: "in_progress")
      end

      it "Moves a snag to Core and to New Feature" do
        sign_in_as(uno)
        patch snag_snag_path(snag), params: { snag: { app: "core", kind: "new_feature" } }
        follow_redirect!
        expect(response.body).to include("Core").and include("New Feature")
        expect(snag.reload).to have_attributes(app: "core", kind: "new_feature")
      end
    end

    context "when an admin filters, sorts or edits in All Snags (Block 3)" do
      it "Shows every status when the Status filter is All Statuses" do
        Snag.statuses.each_key { |status| create(:snag, status: status) }
        sign_in_as(adam)
        get snag_snags_path(status: "all")
        expect(Nokogiri::HTML(response.body).css("[data-testid='all-snag-row']").size).to eq(5)
      end

      it "Sorts by Status in workflow order, by App by name, and by Reported oldest first" do
        create(:snag, summary: "Done in Snag", status: :done, app: "snag", created_at: 3.days.ago)
        create(:snag, summary: "New in Core", status: :new, app: "core", created_at: 2.days.ago)
        create(:snag, summary: "Blocked in Chronicle", status: :blocked, app: "blog_posts", created_at: 1.day.ago)
        sign_in_as(adam)

        get snag_snags_path(status: "all", sort: "status", direction: "asc")
        expect(summaries_in_order(response.body)).to eq([ "New in Core", "Blocked in Chronicle", "Done in Snag" ])
        get snag_snags_path(status: "all", sort: "app", direction: "asc")
        expect(summaries_in_order(response.body)).to eq([ "Blocked in Chronicle", "Done in Snag", "New in Core" ])
        get snag_snags_path(status: "all", sort: "reported", direction: "asc")
        expect(summaries_in_order(response.body)).to eq([ "Done in Snag", "New in Core", "Blocked in Chronicle" ])
      end

      it "Clears Fixed In by saving it empty" do
        snag = create(:snag, fixed_in: "PR-XYZ")
        sign_in_as(adam)
        patch snag_snag_path(snag), params: { snag: { fixed_in: "" } }
        expect(snag.reload.fixed_in).to be_nil
        follow_redirect!
        expect(response.body).not_to include("PR-XYZ")
        expect(Nokogiri::HTML(response.body).at_css("[data-testid='snag-fixed-in']").text.strip).to eq("—")
      end

      it "Lets an admin re-open a Done snag, which the reporter may then edit again" do
        snag = create(:snag, user: uno, status: :done)
        sign_in_as(adam)
        patch snag_snag_path(snag), params: { snag: { status: "new" } }
        expect(snag.reload.status).to eq("new")

        delete session_path
        sign_in_as(uno)
        get edit_snag_snag_path(snag)
        expect(response).to have_http_status(:ok)
      end
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Sends a page past the last one to the last page, keeping the filters" do
      create_list(:snag, 30, user: uno, priority: :high)
      sign_in_as(adam)
      get snag_snags_path(page: 9, priority: "high", sort: "number", direction: "asc")
      expect(response).to redirect_to(snag_snags_path(page: 2, priority: "high", sort: "number", direction: "asc"))
    end

    it "Sends a page past the end of a filter that matches nothing to page 1, once, and shows the empty state" do
      create(:snag, user: uno, kind: :bug)
      sign_in_as(adam)
      get snag_snags_path(page: 3, kind: "new_feature")
      expect(response).to redirect_to(snag_snags_path(page: 1, kind: "new_feature"))

      follow_redirect!
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("No snags match these filters.")
    end

    it "Shows only Uno's own snags on page 2 of My Snags, with others' snags in the database" do
      create_list(:snag, 30, user: ulrika, summary: "Ulrika's snag")
      create_list(:snag, 27, user: uno, summary: "Uno's snag")
      sign_in_as(uno)
      get mine_snag_snags_path(page: 2)
      rows = Nokogiri::HTML(response.body).css("[data-testid='my-snag-row']")
      expect(rows.size).to eq(2)
      expect(rows.map(&:text).join).not_to include("Ulrika's snag")
      expect(count_line(response.body)).to eq("Showing 26–27 of 27 snags")
    end

    it "Sends a page past the last one of My Snags to its last page" do
      create_list(:snag, 27, user: uno)
      sign_in_as(uno)
      get mine_snag_snags_path(page: 9)
      expect(response).to redirect_to(mine_snag_snags_path(page: 2))
    end

    it "Never links a Page that isn't a path on this site, even one written past the model" do
      snag = create(:snag, user: uno)
      snag.update_column(:page_url, "javascript:alert(1)")
      sign_in_as(uno)
      get snag_snag_path(snag)

      page = Nokogiri::HTML(response.body)
      expect(page.at_css("[data-testid='snag-page'] a")).to be_nil
      expect(page.at_css("[data-testid='snag-page']").text.strip).to eq("—")
    end

    it "Doesn't run a script typed into the Description" do
      sign_in_as(uno)
      post snag_snags_path, params: { snag: snag_params[:snag].merge(description: "<div>Hi</div><script>alert(1)</script>") }
      get snag_snag_path(Snag.last)
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Hi")
      expect(response.body).not_to include("<script>alert(1)</script>")
    end

    it "Lists every catalogue app, then Core, in the App dropdown" do
      sign_in_as(uno)
      get new_snag_snag_path
      values = Nokogiri::HTML(response.body).css("select[name='snag[app]'] option").map { |o| o["value"] }
      expect(values).to eq(AppCatalog.all.map { |a| a.key.to_s } + [ "core" ])
    end

    it "Has no route to delete a snag" do
      snag = create(:snag, user: uno)
      sign_in_as(adam)
      delete snag_snag_path(snag)
      expect(response).to have_http_status(:not_found)
      expect(Snag.exists?(snag.id)).to be true
    end

    it "Doesn't show the reporter the Priority" do
      snag = create(:snag, user: uno)
      sign_in_as(uno)
      get snag_snag_path(snag)
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("The Save button does nothing")
      expect(response.body).not_to include("Priority")
    end
    context "when it's My Snags or an edit (Block 2)" do
      it "Lists snags of every status, Done and Won't Do included" do
        Snag.statuses.each_key { |status| create(:snag, user: uno, status: status) }
        sign_in_as(uno)
        get mine_snag_snags_path

        statuses = Nokogiri::HTML(response.body).css("[data-testid='my-snag-status']").map { |cell| cell.text.strip }
        expect(statuses).to contain_exactly("New", "In Progress", "Blocked", "Done", "Won't Do")
      end

      it "Keeps a pasted screenshot when the snag is edited" do
        blob = ActiveStorage::Blob.create_and_upload!(
          io: file_fixture("test_image.png").open, filename: "screenshot.png", content_type: "image/png"
        )
        description = %(<div>See this:</div><action-text-attachment sgid="#{blob.attachable_sgid}"></action-text-attachment>)
        snag = create(:snag, user: uno, description: description)
        sign_in_as(uno)

        get edit_snag_snag_path(snag)
        sent_back = Nokogiri::HTML(response.body).at_css("input[name='snag[description]']")["value"]
        patch snag_snag_path(snag), params: { snag: { summary: "A new summary", description: sent_back } }

        expect(snag.reload.summary).to eq("A new summary")
        expect(snag.description.body.attachables).to contain_exactly(blob)
        get snag_snag_path(snag)
        expect(response.body).to include("screenshot.png")
      end

      it "Fills the Edit form with the snag's values, Core selected, and an Update Snag button that disables while saving" do
        snag = create(:snag, user: uno, app: "core", kind: "other", summary: "Sign-in page is slow")
        sign_in_as(uno)
        get edit_snag_snag_path(snag)

        html = Nokogiri::HTML(response.body)
        expect(html.at_css("input[name='snag[summary]']")["value"]).to eq("Sign-in page is slow")
        expect(html.at_css("select[name='snag[app]'] option[selected]")["value"]).to eq("core")
        expect(html.at_css("select[name='snag[kind]'] option[selected]")["value"]).to eq("other")
        expect(html.at_css("form[action='#{snag_snag_path(snag)}'] input[name='_method']")["value"]).to eq("patch")
        button = html.at_css("[data-testid='snag-update']")
        expect(button.text).to include("Update Snag")
        expect(button["data-turbo-submits-with"]).to eq("Updating…")
      end

      it "Treats /snag/snags/mine as My Snags, not a snag numbered 'mine'" do
        sign_in_as(uno)
        get "/snag/snags/mine"
        expect(response).to have_http_status(:ok)
        expect(response.body).to include("My Snags")
      end
    end
    context "when it's All Snags (Block 3)" do
      it "Ignores unknown filter and sort values" do
        create(:snag, summary: "Older open one", created_at: 2.days.ago)
        create(:snag, summary: "Newer open one", created_at: 1.day.ago)
        sign_in_as(adam)
        get snag_snags_path(status: "urgent", app: "nonsense", kind: "x", priority: "y", user_id: "z",
                            sort: "hack", direction: "sideways")
        expect(response).to have_http_status(:ok)
        expect(summaries_in_order(response.body)).to eq([ "Newer open one", "Older open one" ])
      end

      it "Lists in the Reporter filter only people who have reported, by last name" do
        uno.update!(first_name: "Uno", last_name: "User")
        charlie.update!(first_name: "Charlie", last_name: "Content")
        ulrika
        create(:snag, user: uno)
        create(:snag, user: charlie)
        sign_in_as(adam)
        get snag_snags_path

        options = Nokogiri::HTML(response.body).css("select[name='user_id'] option").map { |o| o.text.strip }
        expect(options).to eq([ "All Reporters", "Charlie Content", "Uno User" ])
      end

      it "Shows an admin both their own and everyone else's snags" do
        create(:snag, user: sam, summary: "Sam's own snag")
        create(:snag, user: uno, summary: "Uno's snag")
        sign_in_as(sam)
        get snag_snags_path
        expect(summaries_in_order(response.body)).to contain_exactly("Sam's own snag", "Uno's snag")
      end
    end
  end
end
