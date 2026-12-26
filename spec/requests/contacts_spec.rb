# spec/requests/contacts_spec.rb
require "rails_helper"

RSpec.describe "Contacts", type: :request do
  let(:alice) { create(:user, first_name: "Alice", last_name: "Anderson") }
  let(:bob)   { create(:user, first_name: "Bob",   last_name: "Bergstrom") }

  # 1) Happy Path ───────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "renders the index for an authenticated user" do
      sign_in_as(alice)
      get contacts_path
      expect(response).to have_http_status(:ok)
    end

    it "sends a pending request to a user found by id" do
      sign_in_as(alice)
      expect {
        post contacts_path, params: { user_id: bob.id }
      }.to change { Contact.where(user: alice, contact: bob, status: "pending").count }.by(1)
      expect(response).to redirect_to(contacts_path)
    end

    it "confirms an incoming pending request" do
      contact = create(:contact, user: alice, contact: bob, status: "pending")
      sign_in_as(bob)
      patch confirm_contact_path(contact)
      expect(contact.reload.status).to eq("confirmed")
      expect(response).to redirect_to(contacts_path)
    end

    it "destroys a confirmed contact when removed by the recipient" do
      contact = create(:contact, user: alice, contact: bob, status: "confirmed")
      sign_in_as(bob)
      expect {
        delete remove_contact_path(contact)
      }.to change(Contact, :count).by(-1)
      expect(response).to redirect_to(contacts_path)
    end

    it "finds matching users by first or last name substring" do
      carol = create(:user, first_name: "Carol", last_name: "Carlsson")
      sign_in_as(alice)
      get search_contacts_path, params: { q: "carl" }
      expect(response).to have_http_status(:ok)
      expect(response.body).to include(carol.first_name)
      expect(response.body).not_to include(bob.first_name)
    end

    it "includes suspended users in search results" do
      suspended = create(:user, first_name: "Sue", last_name: "Suspended", status: "suspended")
      sign_in_as(alice)
      get search_contacts_path, params: { q: "suspended" }
      expect(response.body).to include(suspended.first_name)
    end

    it "shows the target's full name in the request-sent flash message" do
      sign_in_as(alice)
      post contacts_path, params: { user_id: bob.id }
      follow_redirect!
      expect(response.body).to include("Request sent to Bob Bergstrom")
    end

    it "preserves the search query on the redirect after sending a request" do
      sign_in_as(alice)
      post contacts_path, params: { user_id: bob.id, q: "berg" }
      expect(response).to redirect_to(contacts_path(q: "berg"))
    end
  end

  # 2) Negative Path ────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "redirects an unauthenticated request to index" do
      get contacts_path
      expect(response).to redirect_to(new_session_path)
    end

    # Snag #156: Gary is sent to sign in on every Contacts action, not only the list, and nothing changes.
    context "when Gary Guest isn't signed in" do
      let(:uno)    { create(:user, first_name: "Uno", last_name: "User") }
      let(:ulrika) { create(:user, first_name: "Ulrika", last_name: "User") }
      let!(:request_to_ulrika) { create(:contact, user: uno, contact: ulrika, status: "pending") }

      {
        "search"  => -> { get search_contacts_path, params: { q: "User" } },
        "create"  => -> { post contacts_path, params: { user_id: ulrika.id } },
        "confirm" => -> { patch confirm_contact_path(request_to_ulrika) },
        "destroy" => -> { delete remove_contact_path(request_to_ulrika) }
      }.each do |action, request|
        it "Sends Gary to sign in on #{action}, changing no contact" do
          expect { instance_exec(&request) }.not_to change(Contact, :count)
          expect(response).to redirect_to(new_session_path)
          expect(request_to_ulrika.reload.status).to eq("pending")
        end
      end
    end

    it "does not create a contact when no user exists with that id" do
      sign_in_as(alice)
      expect {
        post contacts_path, params: { user_id: -1 }
      }.not_to change(Contact, :count)
      expect(response).to redirect_to(contacts_path)
    end

    it "does not allow the sender to confirm their own outgoing request" do
      contact = create(:contact, user: alice, contact: bob, status: "pending")
      sign_in_as(alice)
      patch confirm_contact_path(contact)
      expect(contact.reload.status).to eq("pending")
    end

    it "does not allow an unrelated user to destroy someone else's contact" do
      contact  = create(:contact, user: alice, contact: bob, status: "confirmed")
      outsider = create(:user)
      sign_in_as(outsider)
      expect {
        delete remove_contact_path(contact)
      }.not_to change(Contact, :count)
    end

    it "excludes pending (unverified) users from search results" do
      pending_user = create(:user, first_name: "Pat", last_name: "Pending", status: "pending")
      sign_in_as(alice)
      get search_contacts_path, params: { q: "pending" }
      expect(response.body).not_to include(pending_user.first_name)
    end

    it "excludes users already related (confirmed, incoming, or outgoing) from search results" do
      confirmed_friend = create(:user, first_name: "Carla", last_name: "Carlsson")
      incoming_friend  = create(:user, first_name: "Carsten", last_name: "Carlberg")
      outgoing_friend  = create(:user, first_name: "Caroline", last_name: "Carlqvist")
      create(:contact, user: alice, contact: confirmed_friend, status: "confirmed")
      create(:contact, user: incoming_friend, contact: alice, status: "pending")
      create(:contact, user: alice, contact: outgoing_friend, status: "pending")

      sign_in_as(alice)
      get search_contacts_path, params: { q: "car" }

      expect(response.body).not_to include(confirmed_friend.first_name)
      expect(response.body).not_to include(incoming_friend.first_name)
      expect(response.body).not_to include(outgoing_friend.first_name)
    end
  end

  # 3) Alternative Paths ─────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "auto-confirms instead of duplicating a row when a reverse pending request already exists" do
      # Bob already has a pending request out to Alice.
      create(:contact, user: bob, contact: alice, status: "pending")
      sign_in_as(alice)

      expect {
        post contacts_path, params: { user_id: bob.id }
      }.not_to change(Contact, :count)

      expect(Contact.confirmed_between?(alice, bob)).to be true
      expect(Contact.where(status: "pending").count).to eq(0)
    end

    it "allows the requester to cancel their own outgoing pending request" do
      contact = create(:contact, user: alice, contact: bob, status: "pending")
      sign_in_as(alice)
      expect {
        delete remove_contact_path(contact)
      }.to change(Contact, :count).by(-1)
    end

    it "returns no results when the search query is blank" do
      sign_in_as(alice)
      get search_contacts_path, params: { q: "" }
      expect(response.body).not_to include(bob.first_name)
    end
  end

  # 4) Edge Cases ───────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "surfaces a validation error rather than crashing when adding yourself" do
      sign_in_as(alice)
      expect {
        post contacts_path, params: { user_id: alice.id }
      }.not_to change(Contact, :count)
      expect(response).to redirect_to(contacts_path)
    end

    it "excludes the current user from their own search results" do
      sign_in_as(alice)
      get search_contacts_path, params: { q: "alice" }
      expect(response.body).not_to include("connect-contact-#{alice.id}")
    end
  end
end
