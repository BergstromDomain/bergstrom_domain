# spec/services/person_event_filter_spec.rb

require "rails_helper"

RSpec.describe PersonEventFilter do
  let(:owner) { create(:user, :content_creator) }

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    describe ".attributes_for" do
      it "Builds the full attribute hash for a person+event row" do
        event_type = create(:event_type, name: "Birthday")
        person = create(:person, :unrestricted, user: owner, first_name: "James", last_name: "Hetfield")
        event = create(:event, user: owner, event_type: event_type, title: "James's Birthday",
          year: 2026, month: 3, day: 15)

        row = described_class::Row.new(person: person, event: event)
        attrs = described_class.attributes_for(row)

        expect(attrs).to eq(
          first_name:     "James",
          last_name:      "Hetfield",
          event_type:     "Birthday",
          title:          "James's Birthday",
          date:           Date.new(2026, 3, 15),
          classification: "contacts",
          person_classification: "unrestricted"
        )
      end

      it "Uses nil for event fields when the row has no event" do
        person = create(:person, user: owner, first_name: "Kirk", last_name: "Hammett")
        row = described_class::Row.new(person: person, event: nil)

        attrs = described_class.attributes_for(row)

        expect(attrs[:event_type]).to be_nil
        expect(attrs[:title]).to be_nil
        expect(attrs[:date]).to be_nil
        expect(attrs[:classification]).to be_nil
        expect(attrs[:person_classification]).to eq("contacts")
      end
    end

    describe ".basic_ast" do
      it "Returns nil (no filter) when every argument is blank" do
        expect(described_class.basic_ast).to be_nil
      end

      it "Builds an AST that matches only on the given First Name" do
        ast = described_class.basic_ast(first_name: "James")
        base = { first_name: "James", last_name: "Hetfield", event_type: "Birthday", title: "X", date: Date.current,
                 classification: "restricted" }

        expect(described_class::EVALUATOR.matches?(ast, base)).to be true
        expect(described_class::EVALUATOR.matches?(ast, base.merge(first_name: "Lars"))).to be false
      end

      it "Combines multiple filters with AND" do
        ast = described_class.basic_ast(first_name: "James", event_type: "Birthday")
        base = { first_name: "James", last_name: "Hetfield", event_type: "Birthday", title: "X", date: Date.current,
                 classification: "restricted" }

        expect(described_class::EVALUATOR.matches?(ast, base)).to be true
        expect(described_class::EVALUATOR.matches?(ast, base.merge(event_type: "Anniversary"))).to be false
      end

      # Event Date matches the anniversary, whatever the year (Snag #88); basic_ast leaves dates to .anniversary?.
      it "Matches an event whose day and month fall in the period, in any year or none" do
        january = described_class.anniversaries(Date.new(2026, 1, 1)..Date.new(2026, 1, 31))

        expect(described_class.anniversary?(build(:event, day: 15, month: 1, year: 1963), january)).to be true
        expect(described_class.anniversary?(build(:event, :no_year, day: 31, month: 1), january)).to be true
        expect(described_class.anniversary?(build(:event, day: 1, month: 2, year: 2026), january)).to be false
      end

      it "Builds an AST that matches only on the given Classification" do
        ast = described_class.basic_ast(classification: "unrestricted")
        base = { first_name: "X", last_name: "Y", event_type: "Z", title: "X", date: Date.current }

        expect(described_class::EVALUATOR.matches?(ast, base.merge(classification: "unrestricted"))).to be true
        expect(described_class::EVALUATOR.matches?(ast, base.merge(classification: "contacts"))).to be false
      end
    end

    describe ".sort" do
      it "Sorts rows by Last Name ascending and descending" do
        ulrich   = described_class::Row.new(person: create(:person, user: owner, first_name: "Lars", last_name: "Ulrich"), event: nil)
        hetfield = described_class::Row.new(person: create(:person, user: owner, first_name: "James", last_name: "Hetfield"), event: nil)

        expect(described_class.sort([ ulrich, hetfield ], :last_name, "asc")).to eq([ hetfield, ulrich ])
        expect(described_class.sort([ ulrich, hetfield ], :last_name, "desc")).to eq([ ulrich, hetfield ])
      end
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    describe ".basic_ast" do
      it "Returns false for every field when the filter doesn't match" do
        ast = described_class.basic_ast(first_name: "James", last_name: "Hetfield")
        base = { first_name: "Lars", last_name: "Ulrich", event_type: "Birthday", title: "X", date: Date.current }

        expect(described_class::EVALUATOR.matches?(ast, base)).to be false
      end
    end
  end

  # 3) Alternative Paths ───────────────────────────────────────────────────────
  describe "Alternative Paths" do
    # Snag #89: Classification is the event's; the person's is its own SQL field.
    it "Matches person_classification on the person's Visibility in SQL mode" do
      ast = Jql::Parser.parse('person_classification = "unrestricted"')
      described_class::EVALUATOR.validate!(ast)
      base = { first_name: "X", last_name: "Y", event_type: "Z", title: "X", classification: "restricted" }

      expect(described_class::EVALUATOR.matches?(ast, base.merge(person_classification: "unrestricted"))).to be true
      expect(described_class::EVALUATOR.matches?(ast, base.merge(person_classification: "restricted"))).to be false
    end

    it "Keeps SQL mode's date comparing the full date, year included" do
      ast = Jql::Parser.parse('date >= "2026-01-01"')
      base = { first_name: "X", last_name: "Y", event_type: "Z", title: "X", classification: "restricted" }

      expect(described_class::EVALUATOR.matches?(ast, base.merge(date: Date.new(2026, 3, 15)))).to be true
      expect(described_class::EVALUATOR.matches?(ast, base.merge(date: Date.new(1963, 3, 15)))).to be false
    end

    describe ".attributes_for" do
      it "Returns nil for date when the event's date is incomplete (no year)" do
        person = create(:person, user: owner)
        event = create(:event, user: owner, title: "Undated", year: nil, month: 6, day: 1)
        row = described_class::Row.new(person: person, event: event)

        expect(described_class.attributes_for(row)[:date]).to be_nil
      end
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    describe ".sort" do
      it "Sorts rows with a nil sort value last, regardless of direction" do
        dated   = described_class::Row.new(person: create(:person, user: owner, last_name: "A"),
          event: create(:event, user: owner, title: "Dated", year: 2026, month: 1, day: 1))
        undated = described_class::Row.new(person: create(:person, user: owner, last_name: "B"), event: nil)

        expect(described_class.sort([ undated, dated ], :date, "asc").last).to eq(undated)
        expect(described_class.sort([ undated, dated ], :date, "desc").last).to eq(undated)
      end
    end

    describe ".anniversary?" do
      it "Matches 31 December and 1 January in a week that crosses New Year" do
        week = described_class.anniversaries(Date.new(2026, 12, 28)..Date.new(2027, 1, 3))

        expect(described_class.anniversary?(build(:event, day: 31, month: 12, year: 1980), week)).to be true
        expect(described_class.anniversary?(build(:event, :no_year, day: 1, month: 1), week)).to be true
        expect(described_class.anniversary?(build(:event, day: 4, month: 1, year: 1980), week)).to be false
      end

      it "Doesn't match 29 February in a year without one" do
        year_2027 = described_class.anniversaries(Date.new(2027, 1, 1)..Date.new(2027, 12, 31))
        year_2028 = described_class.anniversaries(Date.new(2028, 1, 1)..Date.new(2028, 12, 31))
        leap_day = build(:event, :no_year, day: 29, month: 2)

        expect(described_class.anniversary?(leap_day, year_2027)).to be false
        expect(described_class.anniversary?(leap_day, year_2028)).to be true
      end
    end
  end
end
