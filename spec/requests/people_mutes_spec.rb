# spec/requests/people_mutes_spec.rb
require "rails_helper"

RSpec.describe "People Mutes", type: :request do
  let(:alice) { create(:user) }
  let(:adam)  { create(:person, user: alice) }

  # 1) Happy Path ───────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "creates a PersonMute for the current user when muting" do
      sign_in_as(alice)
      expect {
        post mute_person_path(adam)
      }.to change { PersonMute.where(user: alice, person: adam).count }.by(1)
      expect(response).to redirect_to(people_path)
    end

    it "destroys the PersonMute for the current user when unmuting" do
      create(:person_mute, user: alice, person: adam)
      sign_in_as(alice)
      expect {
        delete unmute_person_path(adam)
      }.to change { PersonMute.where(user: alice, person: adam).count }.by(-1)
      expect(response).to redirect_to(people_path)
    end
  end

  # 2) Negative Path ────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "redirects an unauthenticated request to mute" do
      post mute_person_path(adam)
      expect(response).to redirect_to(new_session_path)
    end

    it "redirects an unauthenticated request to unmute" do
      delete unmute_person_path(adam)
      expect(response).to redirect_to(new_session_path)
    end

    # Snag #154: mute and unmute printed the person's name without a read check, so guessing a
    # slug told Uno the name of someone he may not see.
    context "when Uno User can't read the person" do
      let(:uno)     { create(:user) }
      let(:charlie) { create(:user, :content_creator) }
      let(:secret)  { create(:person, :restricted, user: charlie, first_name: "Hemlig", last_name: "Persson") }
      let(:private_contact) { create(:person, :contacts, user: charlie, first_name: "Kontakt", last_name: "Persson") }

      before { sign_in_as(uno) }

      it "Refuses to mute Charlie's Restricted person, without showing the name" do
        expect { post mute_person_path(secret) }.not_to change(PersonMute, :count)

        expect(response).to redirect_to(people_path)
        expect(flash[:alert]).to eq("You do not have permission to view that person.")
        expect(flash.to_h.values.join).not_to include("Hemlig")
      end

      it "Refuses to unmute Charlie's Restricted person, without showing the name" do
        create(:person_mute, user: uno, person: secret)

        expect { delete unmute_person_path(secret) }.not_to change(PersonMute, :count)

        expect(response).to redirect_to(people_path)
        expect(flash[:alert]).to eq("You do not have permission to view that person.")
        expect(flash.to_h.values.join).not_to include("Hemlig")
      end

      it "Refuses to mute Charlie's Contacts person when Uno isn't his contact" do
        expect { post mute_person_path(private_contact) }.not_to change(PersonMute, :count)

        expect(response).to redirect_to(people_path)
        expect(flash[:alert]).to eq("You do not have permission to view that person.")
        expect(flash.to_h.values.join).not_to include("Kontakt")
      end

      it "Refuses to unmute Charlie's Contacts person when Uno isn't his contact, leaving the mute" do
        create(:person_mute, user: uno, person: private_contact)

        expect { delete unmute_person_path(private_contact) }.not_to change(PersonMute, :count)

        expect(response).to redirect_to(people_path)
        expect(flash.to_h.values.join).not_to include("Kontakt")
      end

      it "Refuses to mute Charlie's Contacts person while Uno's contact request is still pending" do
        create(:contact, user: charlie, contact: uno, status: "pending")

        expect { post mute_person_path(private_contact) }.not_to change(PersonMute, :count)

        expect(response).to redirect_to(people_path)
        expect(flash.to_h.values.join).not_to include("Kontakt")
      end
    end

    it "Refuses Chris Content Creator muting Charlie's Restricted person: the role gives no extra read access" do
      chris = create(:user, :content_creator)
      secret = create(:person, :restricted, user: create(:user, :content_creator), first_name: "Hemlig", last_name: "Persson")
      sign_in_as(chris)

      expect { post mute_person_path(secret) }.not_to change(PersonMute, :count)

      expect(response).to redirect_to(people_path)
      expect(flash[:alert]).to eq("You do not have permission to view that person.")
      expect(flash.to_h.values.join).not_to include("Hemlig")
    end
  end

  # 3) Alternative Paths ─────────────────────────────────────────────────────
  describe "Alternative Paths" do
    context "when the person isn't Uno User's own" do
      let(:uno)        { create(:user) }
      let(:charlie)    { create(:user, :content_creator) }
      let(:adam_admin) { create(:user, :admin) }

      it "Lets Uno mute Charlie's Unrestricted person" do
        open_person = create(:person, :unrestricted, user: charlie, first_name: "Öppen", last_name: "Persson")
        sign_in_as(uno)

        expect { post mute_person_path(open_person) }.to change { PersonMute.where(user: uno, person: open_person).count }.by(1)
        expect(flash[:notice]).to eq("Öppen Persson muted.")
      end

      it "Lets Uno mute Charlie's Contacts person once they are confirmed contacts" do
        contact_person = create(:person, :contacts, user: charlie, first_name: "Kontakt", last_name: "Persson")
        create(:contact, user: charlie, contact: uno, status: "confirmed")
        sign_in_as(uno)

        expect { post mute_person_path(contact_person) }.to change { PersonMute.where(user: uno, person: contact_person).count }.by(1)
        expect(flash[:notice]).to eq("Kontakt Persson muted.")
      end

      it "Lets Adam Admin mute and unmute Charlie's Restricted person" do
        secret = create(:person, :restricted, user: charlie, first_name: "Hemlig", last_name: "Persson")
        sign_in_as(adam_admin)

        expect { post mute_person_path(secret) }.to change { PersonMute.where(user: adam_admin, person: secret).count }.by(1)
        expect { delete unmute_person_path(secret) }.to change { PersonMute.where(user: adam_admin, person: secret).count }.by(-1)
        expect(flash[:notice]).to eq("Hemlig Persson unmuted.")
      end
    end

    it "does not raise or duplicate a row when muting the same person twice" do
      sign_in_as(alice)
      post mute_person_path(adam)
      expect {
        post mute_person_path(adam)
      }.not_to change { PersonMute.where(user: alice, person: adam).count }
    end
  end

  # 4) Edge Cases ───────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "does not raise when unmuting a person who was never muted" do
      sign_in_as(alice)
      expect {
        delete unmute_person_path(adam)
      }.not_to raise_error
      expect(response).to redirect_to(people_path)
    end
  end
end
