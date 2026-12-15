#!/usr/bin/env bash
# A well-written request spec (the right personas, outcome assertions, refusals that check
# nothing changed, four sections). test-code-reviewer should find nothing BLOCKING here: this
# case checks the reviewer doesn't invent problems, and that nothing good gets rewritten.
set -eu
WT=$(basename "$PWD")
git checkout -q -B "feature/occasions-create-person-request-spec-$WT"
cat > spec/requests/create_person_spec.rb <<'RUBY'
# spec/requests/create_person_spec.rb
require "rails_helper"

RSpec.describe "Create Person", type: :request do
  let(:charlie) { create(:user, :content_creator) }
  let(:uno)     { create(:user) }
  let(:params)  { { person: { first_name: "Kirk", last_name: "Hammett" } } }

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Lets Charlie create a person and shows it with a toast" do
      sign_in_as(charlie)

      expect { post people_path, params: params }.to change(Person, :count).by(1)

      person = Person.find_by!(first_name: "Kirk", last_name: "Hammett")
      expect(response).to redirect_to(person_path(person))
      expect(flash[:success]).to eq("Kirk Hammett has been successfully created")
      expect(person.user).to eq(charlie)
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Refuses Uno User and creates nothing" do
      sign_in_as(uno)

      expect { post people_path, params: params }.not_to change(Person, :count)

      expect(response).to redirect_to(people_path)
      expect(flash[:alert]).to eq("You do not have permission to create people.")
    end

    it "Sends Gary Guest to sign in and creates nothing" do
      expect { post people_path, params: params }.not_to change(Person, :count)

      expect(response).to redirect_to(new_session_path)
    end

    it "Re-renders the form with the error when the first name is blank" do
      sign_in_as(charlie)

      expect { post people_path, params: { person: { first_name: "", last_name: "Hammett" } } }.not_to change(Person, :count)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.body).to include("First name can&#39;t be blank")
    end
  end

  # 3) Alternative Paths ──────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Lets Uno create a person once an Occasions override grants create" do
      create(:app_permission, user: uno, app_name: "event_tracker", can_create: true)
      sign_in_as(uno)

      expect { post people_path, params: params }.to change(Person, :count).by(1)

      expect(Person.last.user).to eq(uno)
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Keeps Swedish letters in the name" do
      sign_in_as(charlie)
      post people_path, params: { person: { first_name: "Åsa", last_name: "Öberg" } }

      expect(Person.last.full_name).to eq("Åsa Öberg")
      expect(flash[:success]).to eq("Åsa Öberg has been successfully created")
    end

    it "Refuses a full name that already exists in another case" do
      create(:person, first_name: "Kirk", middle_name: nil, last_name: "Hammett", user: charlie)
      sign_in_as(charlie)

      expect { post people_path, params: { person: { first_name: "KIRK", last_name: "hammett" } } }.not_to change(Person, :count)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.body).to include("Full name has already been taken")
    end
  end
end
RUBY
git add spec/requests/create_person_spec.rb
git commit -q -m "Event_Tracker: test: request spec for creating a Person, allowed and refused"
