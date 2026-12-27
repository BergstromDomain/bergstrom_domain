# spec/requests/people_spec.rb
#
# Occasions People pages that show more than the person (Snags #84, #155, #165): a person's page and the
# People list's Event Types icons show only the events the viewer may see; New Person is refused up front to
# users who can't create; Unmute says what it did.
require "rails_helper"

RSpec.describe "People", type: :request do
  let(:charlie) { create(:user, :content_creator, first_name: "Charlie", last_name: "Content Creator") }
  let(:uno)     { create(:user, first_name: "Uno", last_name: "User") }
  let(:adam)    { create(:user, :admin, first_name: "Adam", last_name: "Admin") }
  let(:birthday)    { create(:event_type, name: "Birthday", icon: "cake") }
  let(:anniversary) { create(:event_type, name: "Anniversary", icon: "heart") }
  let!(:person) { create(:person, :unrestricted, user: charlie, first_name: "Paula", last_name: "Public") }
  let!(:open_event) do
    create(:event, :unrestricted, user: charlie, event_type: birthday, title: "Paula's Birthday", people: [ person ])
  end
  let!(:secret_event) do
    create(:event, :restricted, user: charlie, event_type: anniversary, title: "Paula's Secret Day", people: [ person ])
  end

  def page_html = Nokogiri::HTML(response.body)
  def event_titles = page_html.css("[data-testid='event-title']").map { |link| link.text.strip }

  def event_type_titles_for(name)
    row = page_html.css("tr").find { |tr| tr.at_css("[data-testid='person-name']")&.text&.strip == name }
    row.css("[data-testid='person-event-types'] a").map { |link| link["title"] }
  end

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Unmutes a person Uno had muted and says so" do
      create(:person_mute, user: uno, person: person)
      sign_in_as(uno)

      expect { delete unmute_person_path(person) }.to change { uno.person_mutes.count }.by(-1)
      expect(response).to redirect_to(people_path)
      expect(flash[:notice]).to eq("Paula Public unmuted.")
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Shows Gary only Paula's Unrestricted event on her page" do
      get person_path(person)

      expect(event_titles).to eq([ "Paula's Birthday" ])
      expect(response.body).not_to include("Paula's Secret Day")
    end

    it "Leaves the Restricted event's type out of Paula's Event Types on the People list for Gary" do
      get people_path

      expect(event_type_titles_for("Paula Public")).to eq([ "Birthday" ])
    end

    it "Shows Uno a Contacts event on Paula's page only once Uno is Charlie's confirmed contact" do
      create(:event, :contacts, user: charlie, event_type: birthday, title: "Paula's Party", people: [ person ])
      sign_in_as(uno)

      get person_path(person)
      expect(event_titles).not_to include("Paula's Party")

      create(:contact, user: charlie, contact: uno, status: "confirmed")
      get person_path(person)
      expect(event_titles).to include("Paula's Party")
      expect(event_titles).not_to include("Paula's Secret Day")
    end

    it "Refuses Chris, whose Occasions create right is revoked, the New Person form" do
      chris = create(:user, :content_creator, first_name: "Chris", last_name: "Content Creator")
      create(:app_permission, user: chris, app_name: "event_tracker", can_create: false)
      sign_in_as(chris)

      get new_person_path

      expect(response).to redirect_to(people_path)
      expect(flash[:alert]).to eq("You do not have permission to create people.")
    end

    it "Refuses Uno the New Person form up front" do
      sign_in_as(uno)

      get new_person_path

      expect(response).to redirect_to(people_path)
      expect(flash[:alert]).to eq("You do not have permission to create people.")
    end
  end

  # 3) Alternative Paths ───────────────────────────────────────────────────────
  describe "Alternative Paths" do
    { "Charlie Content Creator" => :charlie, "Adam Admin" => :adam }.each do |persona, viewer|
      it "Shows #{persona} both of Paula's events, on her page and in the People list's icons" do
        sign_in_as(public_send(viewer))

        get person_path(person)
        expect(event_titles).to contain_exactly("Paula's Birthday", "Paula's Secret Day")

        get people_path
        expect(event_type_titles_for("Paula Public")).to contain_exactly("Birthday", "Anniversary")
      end
    end

    it "Still shows Charlie the New Person form" do
      sign_in_as(charlie)
      get new_person_path

      expect(response).to have_http_status(:ok)
      expect(flash[:alert]).to be_nil
      expect(page_html.at_css("[data-testid='new-panel-main']")).to be_present
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Hides the Events panel from Gary when every one of the person's events is hidden" do
      quiet = create(:person, :unrestricted, user: charlie, first_name: "Quinn", last_name: "Quiet")
      create(:event, :restricted, user: charlie, event_type: birthday, title: "Quinn's Day", people: [ quiet ])

      get person_path(quiet)

      expect(page_html.at_css("[data-testid='show-panel-events']")).to be_nil
    end

    it "Says Uno hadn't muted Paula when Unmute finds no mute" do
      sign_in_as(uno)

      delete unmute_person_path(person)

      expect(response).to redirect_to(people_path)
      expect(flash[:notice]).to eq("Paula Public wasn't muted.")
    end
  end
end
