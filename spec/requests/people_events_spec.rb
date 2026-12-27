# spec/requests/people_events_spec.rb
#
# Filter People and Events' Basic filters (Snags #88, #89): Event Date's Today / This Week / This Month / This
# Year match the anniversary (day and month) across the whole period, so a birthday later this month and an
# event without a year show; Classification is the event's Visibility.
require "rails_helper"

RSpec.describe "Filter People and Events", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:charlie)  { create(:user, :content_creator, first_name: "Charlie", last_name: "Content Creator") }
  let(:uno)      { create(:user, first_name: "Uno", last_name: "User") }
  let(:birthday) { create(:event_type, name: "Birthday") }
  let!(:paula)   { create(:person, :unrestricted, user: charlie, first_name: "Paula", last_name: "Public") }

  def titles = Nokogiri::HTML(response.body).css("[data-testid='filter-row-title']").map { |cell| cell.text.strip }
  def first_names = Nokogiri::HTML(response.body).css("[data-testid='filter-row-first-name']").map { |cell| cell.text.strip }

  def event_on(date, title, year: 1970, classification: :unrestricted)
    create(:event, classification, user: charlie, event_type: birthday, title: title, day: date.day,
           month: date.month, year: year, people: [ paula ])
  end

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Lists, under This Month, a birthday later this month and one without a year" do
      travel_to Date.new(2026, 6, 10) do
        event_on(Date.new(2026, 6, 25), "Later This Month")
        event_on(Date.new(2026, 6, 3), "No Year", year: nil)
        sign_in_as(uno)

        get filter_people_events_path(date: "this_month")

        expect(titles).to contain_exactly("Later This Month", "No Year")
      end
    end

    it "Lists Charlie's Restricted event on Paula, who is Unrestricted, under Classification Restricted" do
      event_on(Date.new(2026, 1, 5), "Charlie's Secret", classification: :restricted)
      event_on(Date.new(2026, 1, 6), "Paula's Open Day")
      sign_in_as(charlie)

      get filter_people_events_path(classification: "restricted")

      expect(titles).to eq([ "Charlie's Secret" ])
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Leaves next month's birthday and a person without events out of This Month" do
      travel_to Date.new(2026, 6, 10) do
        event_on(Date.new(2026, 7, 1), "Next Month")
        event_on(Date.new(2026, 6, 25), "Later This Month")
        create(:person, :unrestricted, user: charlie, first_name: "Eventless", last_name: "Person")

        get filter_people_events_path(date: "this_month")

        expect(titles).to eq([ "Later This Month" ])
        expect(first_names).to eq([ "Paula" ])
      end
    end

    it "Doesn't show Uno Charlie's Restricted event under Classification Restricted" do
      event_on(Date.new(2026, 1, 5), "Charlie's Secret", classification: :restricted)
      event_on(Date.new(2026, 1, 6), "Paula's Open Day")
      sign_in_as(uno)

      get filter_people_events_path(classification: "restricted")
      expect(titles).to be_empty
      get filter_people_events_path(classification: "unrestricted")
      expect(titles).to eq([ "Paula's Open Day" ])
    end
  end

  # 3) Alternative Paths ───────────────────────────────────────────────────────
  describe "Alternative Paths" do
    # The Event Date dropdown is Basic's; a date left in the URL doesn't narrow an SQL query.
    it "Ignores a stray Event Date in SQL mode, comparing the full date" do
      travel_to Date.new(2026, 6, 10) do
        event_on(Date.new(2026, 3, 1), "This Year In March", year: 2026)
        event_on(Date.new(2026, 6, 20), "June Long Ago", year: 1970)

        get filter_people_events_path(mode: "sql", query: 'date >= "2026-01-01"', date: "this_month")

        expect(titles).to eq([ "This Year In March" ])
      end
    end

    it "Downloads the same anniversary rows as Filter shows under This Month" do
      travel_to Date.new(2026, 6, 10) do
        event_on(Date.new(2026, 6, 25), "Later This Month")
        event_on(Date.new(2026, 6, 3), "No Year", year: nil)
        event_on(Date.new(2026, 7, 1), "Next Month")
        sign_in_as(charlie)

        get csv_people_events_exports_path(date: "this_month")

        csv_titles = CSV.parse(response.body, headers: true).map { |row| row["Event title"] }
        expect(csv_titles).to contain_exactly("Later This Month", "No Year")
      end
    end

    it "Lists, under Today, an event whose anniversary is today" do
      travel_to Date.new(2026, 6, 10) do
        event_on(Date.new(2026, 6, 10), "Today's Anniversary", year: 1999)
        event_on(Date.new(2026, 6, 11), "Tomorrow")

        get filter_people_events_path(date: "today")

        expect(titles).to eq([ "Today's Anniversary" ])
      end
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Lists, under This Week, 31 December and 1 January in a week that crosses New Year" do
      travel_to Date.new(2026, 12, 30) do
        event_on(Date.new(2026, 12, 31), "New Year's Eve", year: 1980)
        event_on(Date.new(2027, 1, 1), "New Year's Day", year: nil)
        event_on(Date.new(2027, 1, 4), "After The Week")

        get filter_people_events_path(date: "this_week")

        expect(titles).to contain_exactly("New Year's Eve", "New Year's Day")
      end
    end

    it "Leaves a person without events out when a Classification is chosen" do
      event_on(Date.new(2026, 1, 5), "Paula's Open Day")
      create(:person, :unrestricted, user: charlie, first_name: "Eventless", last_name: "Person")

      get filter_people_events_path(classification: "unrestricted")

      expect(response).to have_http_status(:ok)
      expect(first_names).to eq([ "Paula" ])
    end
  end
end
