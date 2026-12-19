# spec/requests/snags_spec.rb
require "rails_helper"

RSpec.describe "Snags", type: :request do
  let(:uno)     { create(:user) }
  let(:ulrika)  { create(:user) }
  let(:charlie) { create(:user, :content_creator) }
  let(:adam)    { create(:user, :admin) }
  let(:sam)     { create(:user, :system_admin) }

  let(:snag_params) do
    { snag: { summary: "The Save button does nothing", description: "<div>I clicked Save.</div>",
              app: "recipes", kind: "bug" } }
  end

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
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
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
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
        expect(flash[:alert]).to eq("Not authorised.")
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
        expect(flash[:alert]).to eq("Not authorised.")
      end

      it "Refuses the reporter's update once the snag is In Progress (a form opened while it was New)" do
        snag.update!(status: :in_progress)
        sign_in_as(uno)
        patch snag_snag_path(snag), params: edit_params
        expect(response).to redirect_to(snag_snag_path(snag))
        expect(flash[:alert]).to eq("Not authorised.")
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
  end

  # 3) Alternative Paths ──────────────────────────────────────────────────────
  describe "Alternative Paths" do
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
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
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
  end
end
