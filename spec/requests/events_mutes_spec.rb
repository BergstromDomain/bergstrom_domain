# spec/requests/events_mutes_spec.rb
require "rails_helper"

RSpec.describe "Events Mutes", type: :request do
  let(:alice)   { create(:user) }
  let(:wedding) { create(:event, user: alice) }

  # 1) Happy Path ───────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "creates an EventMute for the current user when muting" do
      sign_in_as(alice)
      expect {
        post mute_event_path(wedding)
      }.to change { EventMute.where(user: alice, event: wedding).count }.by(1)
      expect(response).to redirect_to(events_path)
    end

    it "destroys the EventMute for the current user when unmuting" do
      create(:event_mute, user: alice, event: wedding)
      sign_in_as(alice)
      expect {
        delete unmute_event_path(wedding)
      }.to change { EventMute.where(user: alice, event: wedding).count }.by(-1)
      expect(response).to redirect_to(events_path)
    end
  end

  # 2) Negative Path ────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "redirects an unauthenticated request to mute" do
      post mute_event_path(wedding)
      expect(response).to redirect_to(new_session_path)
    end

    it "redirects an unauthenticated request to unmute" do
      delete unmute_event_path(wedding)
      expect(response).to redirect_to(new_session_path)
    end

    # Same leak as Snag #154 for people: mute and unmute printed the event's title without a read
    # check, so guessing a slug told Uno the title of an event he may not see.
    context "when Uno User can't read the event" do
      let(:uno)     { create(:user) }
      let(:charlie) { create(:user, :content_creator) }
      let(:secret)  { create(:event, :restricted, user: charlie, title: "Hemligt Kalas") }
      let(:private_event) { create(:event, :contacts, user: charlie, title: "Kontaktkalas") }

      before { sign_in_as(uno) }

      it "Refuses to mute Charlie's Restricted event, without showing the title" do
        expect { post mute_event_path(secret) }.not_to change(EventMute, :count)

        expect(response).to redirect_to(events_path)
        expect(flash[:alert]).to eq("You do not have permission to view that event.")
        expect(flash.to_h.values.join).not_to include("Hemligt")
      end

      it "Refuses to unmute Charlie's Restricted event, without showing the title" do
        create(:event_mute, user: uno, event: secret)

        expect { delete unmute_event_path(secret) }.not_to change(EventMute, :count)

        expect(response).to redirect_to(events_path)
        expect(flash[:alert]).to eq("You do not have permission to view that event.")
        expect(flash.to_h.values.join).not_to include("Hemligt")
      end

      it "Refuses to mute Charlie's Contacts event when Uno isn't his contact" do
        expect { post mute_event_path(private_event) }.not_to change(EventMute, :count)

        expect(response).to redirect_to(events_path)
        expect(flash[:alert]).to eq("You do not have permission to view that event.")
        expect(flash.to_h.values.join).not_to include("Kontaktkalas")
      end

      it "Refuses to unmute Charlie's Contacts event when Uno isn't his contact, leaving the mute" do
        create(:event_mute, user: uno, event: private_event)

        expect { delete unmute_event_path(private_event) }.not_to change(EventMute, :count)

        expect(response).to redirect_to(events_path)
        expect(flash.to_h.values.join).not_to include("Kontaktkalas")
      end

      it "Refuses to mute Charlie's Contacts event while Uno's contact request is still pending" do
        create(:contact, user: charlie, contact: uno, status: "pending")

        expect { post mute_event_path(private_event) }.not_to change(EventMute, :count)

        expect(response).to redirect_to(events_path)
        expect(flash.to_h.values.join).not_to include("Kontaktkalas")
      end
    end

    it "Refuses Chris Content Creator muting Charlie's Restricted event: the role gives no extra read access" do
      chris = create(:user, :content_creator)
      secret = create(:event, :restricted, user: create(:user, :content_creator), title: "Hemligt Kalas")
      sign_in_as(chris)

      expect { post mute_event_path(secret) }.not_to change(EventMute, :count)

      expect(response).to redirect_to(events_path)
      expect(flash[:alert]).to eq("You do not have permission to view that event.")
      expect(flash.to_h.values.join).not_to include("Hemligt")
    end
  end

  # 3) Alternative Paths ─────────────────────────────────────────────────────
  describe "Alternative Paths" do
    context "when the event isn't Uno User's own" do
      let(:uno)        { create(:user) }
      let(:charlie)    { create(:user, :content_creator) }
      let(:adam_admin) { create(:user, :admin) }

      it "Lets Uno mute Charlie's Unrestricted event" do
        open_event = create(:event, :unrestricted, user: charlie, title: "Öppet Kalas")
        sign_in_as(uno)

        expect { post mute_event_path(open_event) }.to change { EventMute.where(user: uno, event: open_event).count }.by(1)
        expect(flash[:notice]).to eq("Öppet Kalas muted.")
      end

      it "Lets Uno mute Charlie's Contacts event once they are confirmed contacts" do
        contact_event = create(:event, :contacts, user: charlie, title: "Kontaktkalas")
        create(:contact, user: charlie, contact: uno, status: "confirmed")
        sign_in_as(uno)

        expect { post mute_event_path(contact_event) }.to change { EventMute.where(user: uno, event: contact_event).count }.by(1)
        expect(response).to redirect_to(events_path)
        expect(flash[:notice]).to eq("Kontaktkalas muted.")
      end

      it "Lets Adam Admin mute and unmute Charlie's Restricted event" do
        secret = create(:event, :restricted, user: charlie, title: "Hemligt Kalas")
        sign_in_as(adam_admin)

        expect { post mute_event_path(secret) }.to change { EventMute.where(user: adam_admin, event: secret).count }.by(1)
        expect { delete unmute_event_path(secret) }.to change { EventMute.where(user: adam_admin, event: secret).count }.by(-1)
        expect(flash[:notice]).to eq("Hemligt Kalas unmuted.")
      end
    end

    it "does not raise or duplicate a row when muting the same event twice" do
      sign_in_as(alice)
      post mute_event_path(wedding)
      expect {
        post mute_event_path(wedding)
      }.not_to change { EventMute.where(user: alice, event: wedding).count }
    end
  end

  # 4) Edge Cases ───────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "does not raise when unmuting an event that was never muted" do
      sign_in_as(alice)
      expect {
        delete unmute_event_path(wedding)
      }.not_to raise_error
      expect(response).to redirect_to(events_path)
    end
  end
end
