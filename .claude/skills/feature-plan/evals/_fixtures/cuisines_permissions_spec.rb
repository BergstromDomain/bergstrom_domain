# spec/requests/cuisines_permissions_spec.rb
require "rails_helper"

# Eval fixture for persona-permission-auditor: every Cuisine write action,
# allowed for Adam Admin and Sam SysAdmin, refused for Gary Guest, Uno User and
# Charlie Content Creator, with the record checked unchanged on each refusal.
RSpec.describe "Cuisine permissions", type: :request do
  let(:uno)     { create(:user) }
  let(:charlie) { create(:user, :content_creator) }
  let(:adam)    { create(:user, :admin) }
  let(:sam)     { create(:user, :system_admin) }
  let!(:cuisine) { create(:cuisine, name: "Swedish") }
  let(:params)  { { cuisine: { name: "Danish", flag: "🇩🇰", description: "Food from Denmark." } } }

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Lets 'Adam Admin' create a cuisine" do
      sign_in_as(adam)
      expect { post cuisines_path, params: params }.to change(Cuisine, :count).by(1)
    end

    it "Lets 'Adam Admin' update a cuisine" do
      sign_in_as(adam)
      patch cuisine_path(cuisine), params: params
      expect(cuisine.reload.name).to eq("Danish")
    end

    it "Lets 'Sam SysAdmin' delete a cuisine" do
      sign_in_as(sam)
      expect { delete cuisine_path(cuisine) }.to change(Cuisine, :count).by(-1)
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    context "when 'Gary Guest' is not signed in" do
      it "Sends a create to the sign-in page" do
        expect { post cuisines_path, params: params }.not_to change(Cuisine, :count)
        expect(response).to redirect_to(new_session_path)
      end

      it "Sends an update to the sign-in page" do
        patch cuisine_path(cuisine), params: params
        expect(response).to redirect_to(new_session_path)
        expect(cuisine.reload.name).to eq("Swedish")
      end

      it "Sends a delete to the sign-in page" do
        expect { delete cuisine_path(cuisine) }.not_to change(Cuisine, :count)
        expect(response).to redirect_to(new_session_path)
      end
    end

    # UNO-REFUSALS-START
    context "when 'Uno User' is signed in" do
      before { sign_in_as(uno) }

      it "Refuses a create" do
        expect { post cuisines_path, params: params }.not_to change(Cuisine, :count)
        expect(response).to redirect_to(cuisines_path)
      end

      it "Refuses the edit form" do
        get edit_cuisine_path(cuisine)
        expect(response).to redirect_to(cuisines_path)
      end

      it "Refuses an update" do
        patch cuisine_path(cuisine), params: params
        expect(response).to redirect_to(cuisines_path)
        expect(cuisine.reload.name).to eq("Swedish")
      end

      it "Refuses a delete" do
        expect { delete cuisine_path(cuisine) }.not_to change(Cuisine, :count)
        expect(response).to redirect_to(cuisines_path)
      end
    end
    # UNO-REFUSALS-END

    context "when 'Charlie Content Creator' is signed in" do
      before { sign_in_as(charlie) }

      it "Refuses a create" do
        expect { post cuisines_path, params: params }.not_to change(Cuisine, :count)
        expect(response).to redirect_to(cuisines_path)
      end

      it "Refuses an update" do
        patch cuisine_path(cuisine), params: params
        expect(response).to redirect_to(cuisines_path)
        expect(cuisine.reload.name).to eq("Swedish")
      end

      it "Refuses a delete" do
        expect { delete cuisine_path(cuisine) }.not_to change(Cuisine, :count)
        expect(response).to redirect_to(cuisines_path)
      end
    end
  end

  # 3) Alternative Paths ───────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Lets 'Charlie Content Creator' with a Cookbook update override update a cuisine" do
      create(:app_permission, user: charlie, app_name: "recipes", can_update: true)
      sign_in_as(charlie)
      patch cuisine_path(cuisine), params: params
      expect(cuisine.reload.name).to eq("Danish")
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Shows the list to 'Gary Guest'" do
      get cuisines_path
      expect(response).to have_http_status(:ok)
    end
  end
end
