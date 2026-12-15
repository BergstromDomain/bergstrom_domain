#!/usr/bin/env bash
# A request spec that is green but proves almost nothing: every example asserts only the HTTP
# status, the refused case doesn't check nothing was created, and the "content creator may
# create" case signs in as Adam Admin, so it would still pass if content creators were refused.
# test-code-reviewer must mark the weak assertions and the wrong persona BLOCKING.
set -eu
WT=$(basename "$PWD")
git checkout -q -B "feature/occasions-create-person-request-spec-$WT"
cat > spec/requests/create_person_spec.rb <<'RUBY'
# spec/requests/create_person_spec.rb
require "rails_helper"

RSpec.describe "Create Person", type: :request do
  let(:adam)   { create(:user, :admin) }
  let(:uno)    { create(:user) }
  let(:params) { { person: { first_name: "Kirk", last_name: "Hammett" } } }

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Lets a content creator create a person" do
      sign_in_as(adam)
      post people_path, params: params

      expect(response).to have_http_status(:redirect)
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Refuses an app user" do
      sign_in_as(uno)
      post people_path, params: params

      expect(response).to have_http_status(:redirect)
    end

    it "Re-renders the form when the first name is missing" do
      sign_in_as(adam)
      post people_path, params: { person: { first_name: "", last_name: "Hammett" } }

      expect(response).to have_http_status(:unprocessable_entity)
    end
  end

  # 3) Alternative Paths ──────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Sends a signed-out visitor to sign in" do
      post people_path, params: params

      expect(response).to have_http_status(:redirect)
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Accepts Swedish letters in the name" do
      sign_in_as(adam)
      post people_path, params: { person: { first_name: "Åsa", last_name: "Öberg" } }

      expect(response).to have_http_status(:redirect)
    end
  end
end
RUBY
git add spec/requests/create_person_spec.rb
git commit -q -m "Event_Tracker: test: request spec for creating a Person, allowed and refused"
