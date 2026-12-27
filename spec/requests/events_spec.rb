# spec/requests/events_spec.rb
#
# Occasions Events pages that show more than the event (Snags #85, #164, #165): the event pages and Browse
# Events show only the people the viewer may see; Create An Event's People list offers only those people, and
# create and update drop any other person id they're sent (keeping people already on the event); Create An
# Event is refused up front to users who can't create; Unmute says what it did.
require "rails_helper"

RSpec.describe "Events", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  # Shared Party falls on "today", and the by-day/week/month pages look today up again: one fixed day for both.
  around { |example| travel_to(Date.new(2026, 6, 10)) { example.run } }

  let(:charlie) { create(:user, :content_creator, first_name: "Charlie", last_name: "Content Creator") }
  let(:chris)   { create(:user, :content_creator, first_name: "Chris", last_name: "Content Creator") }
  let(:uno)     { create(:user, first_name: "Uno", last_name: "User") }
  let(:adam)    { create(:user, :admin, first_name: "Adam", last_name: "Admin") }
  let(:birthday) { create(:event_type, name: "Birthday") }
  let!(:paula)  { create(:person, :unrestricted, user: charlie, first_name: "Paula", last_name: "Public") }
  let!(:sasha)  { create(:person, :restricted, user: chris, first_name: "Sasha", last_name: "Secret") }
  let!(:shared) do
    create(:event, :unrestricted, user: charlie, event_type: birthday, title: "Shared Party",
           day: Date.current.day, month: Date.current.month, people: [ paula, sasha ])
  end

  def page_html = Nokogiri::HTML(response.body)
  def people_options = page_html.css("select[name='event[person_ids][]'] option").map { |option| option.text.strip }
  def browse_people = page_html.css("[data-testid='event-person']").map { |link| link["title"] }

  def event_params(person_ids, title: "Charlie's Picnic")
    { event: { event_type_id: birthday.id, title: title, day: 5, month: 6, classification: "unrestricted",
               person_ids: person_ids.map(&:to_s) } }
  end

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Unmutes an event Uno had muted and says so" do
      create(:event_mute, user: uno, event: shared)
      sign_in_as(uno)

      expect { delete unmute_event_path(shared) }.to change { uno.event_mutes.count }.by(-1)
      expect(response).to redirect_to(events_path)
      expect(flash[:notice]).to eq("Shared Party unmuted.")
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Shows Gary only Paula on the Shared Party page, not Chris's Restricted Sasha" do
      get event_path(shared)

      people = page_html.at_css("[data-testid='event-people']")
      expect(people.text.strip).to eq("Paula Public")
      expect(response.body).not_to include("Sasha Secret")
    end

    {
      "Browse Events" => -> { events_path },
      "Events by day" => -> { events_by_day_path(date: Date.current.iso8601) },
      "Events by week" => -> { events_by_week_path(date: Date.current.iso8601) },
      "Events by month" => -> { events_by_month_path(month: Date.current.month) }
    }.each do |page, path|
      it "Shows Gary only Paula on #{page}" do
        get instance_exec(&path)

        expect(browse_people).to eq([ "Paula Public" ])
        expect(response.body).not_to include("Sasha Secret")
      end
    end

    it "Shows Uno Charlie's Contacts person on the event only once Uno is Charlie's confirmed contact" do
      cora = create(:person, :contacts, user: charlie, first_name: "Cora", last_name: "Contact")
      shared.people << cora
      sign_in_as(uno)

      get event_path(shared)
      expect(page_html.at_css("[data-testid='event-people']").text).not_to include("Cora Contact")
      get events_path
      expect(browse_people).not_to include("Cora Contact")

      create(:contact, user: charlie, contact: uno, status: "confirmed")
      get event_path(shared)
      expect(page_html.at_css("[data-testid='event-people']").text).to include("Cora Contact")
      get events_path
      expect(browse_people).to include("Cora Contact")
    end

    it "Leaves Chris's Restricted Sasha out of Charlie's People list on Create An Event" do
      sign_in_as(charlie)

      get new_event_path

      expect(people_options).to include("Paula Public")
      expect(people_options).not_to include("Sasha Secret")
    end

    it "Drops Sasha's id from Charlie's new event, linking only Paula" do
      sign_in_as(charlie)

      post events_path, params: event_params([ paula.id, sasha.id ])

      expect(Event.find_by!(title: "Charlie's Picnic").people).to eq([ paula ])
    end

    it "Refuses Uno the Create An Event form up front" do
      sign_in_as(uno)

      get new_event_path

      expect(response).to redirect_to(events_path)
      expect(flash[:alert]).to eq("You do not have permission to create events.")
    end
  end

  # 3) Alternative Paths ───────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Shows Adam both people on the event page and in Browse Events" do
      sign_in_as(adam)

      get event_path(shared)
      expect(page_html.at_css("[data-testid='event-people']").text).to include("Paula Public", "Sasha Secret")

      get events_path
      expect(browse_people).to contain_exactly("Paula Public", "Sasha Secret")
    end

    it "Shows Chris their own Sasha on Charlie's Unrestricted event" do
      sign_in_as(chris)

      get event_path(shared)

      expect(page_html.at_css("[data-testid='event-people']").text).to include("Sasha Secret")
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    # Sasha is already on Charlie's event, so an update that sends her id keeps her.
    it "Keeps Sasha on Shared Party when Charlie saves an edit, though Charlie can't see Sasha elsewhere" do
      sign_in_as(charlie)

      patch event_path(shared), params: event_params([ paula.id, sasha.id ], title: "Shared Party")

      expect(response).to redirect_to(event_path(shared))
      expect(shared.reload.people).to contain_exactly(paula, sasha)
    end

    it "Doesn't let Charlie add Chris's Restricted person to an event she isn't on" do
      lonely = create(:event, :unrestricted, user: charlie, event_type: birthday, title: "Paula Alone", people: [ paula ])
      sign_in_as(charlie)

      patch event_path(lonely), params: event_params([ paula.id, sasha.id ], title: "Paula Alone")

      expect(lonely.reload.people).to eq([ paula ])
    end

    it "Refuses Charlie's new event when the only person sent is one Charlie can't see" do
      sign_in_as(charlie)

      expect { post events_path, params: event_params([ sasha.id ]) }.not_to change(Event, :count)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.body).to include("Event must have at least one person")
      expect(people_options).to include("Paula Public")
      expect(people_options).not_to include("Sasha Secret")
    end

    it "Says Uno hadn't muted Shared Party when Unmute finds no mute" do
      sign_in_as(uno)

      delete unmute_event_path(shared)

      expect(response).to redirect_to(events_path)
      expect(flash[:notice]).to eq("Shared Party wasn't muted.")
    end
  end
end
