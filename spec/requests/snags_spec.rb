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
  end
end
