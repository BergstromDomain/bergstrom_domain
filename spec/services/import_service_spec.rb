# spec/services/import_service_spec.rb
require "rails_helper"

RSpec.describe ImportService do
  let(:user) { create(:user, :content_creator) }

  def csv_file(contents)
    file = Tempfile.new([ "import", ".csv" ])
    file.write(contents)
    file.rewind
    file
  end

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    # Snag #87: what Download writes, Import reads back: a yearless date and a person without events.
    it "Imports its own Download back: a yearless event and a person with no events" do
      birthday = create(:event_type, name: "Birthday")
      kirk = create(:person, user: user, first_name: "Kirk", last_name: "Hammett")
      lars = create(:person, user: user, first_name: "Lars", last_name: "Ulrich")
      event = create(:event, :no_year, user: user, event_type: birthday, title: "Kirk's Birthday", day: 18, month: 11,
                     people: [ kirk ])
      rows = [ PersonEventFilter::Row.new(person: kirk, event: event), PersonEventFilter::Row.new(person: lars, event: nil) ]
      download = ExportService.new(rows).generate_csv
      [ event, kirk, lars ].each(&:destroy!) # so the import has to make them again

      result = ImportService.new(user, csv_file(download)).import

      expect(result).to have_attributes(imported_count: 2, failed_count: 0)
      imported = Event.find_by!(title: "Kirk's Birthday")
      expect(imported).to have_attributes(day: 18, month: 11, year: nil, user: user)
      expect(imported.people.map(&:first_name)).to eq([ "Kirk" ])
      imported_lars = Person.find_by!(user: user, first_name: "Lars", last_name: "Ulrich")
      expect(imported_lars.events).to be_empty
    end

    it "Returns the correct imported_count and failed_count" do
      create(:event_type, name: "Birthday")
      csv = csv_file(<<~CSV)
        First name,Last name,Event type,Event title,Event date
        James,Hetfield,Birthday,James's Birthday,1963-08-03
        Lars,Ulrich,Birthday,Lars's Birthday,1963-12-26
      CSV

      result = ImportService.new(user, csv).import

      expect(result.imported_count).to eq(2)
      expect(result.failed_count).to eq(0)
      expect(result.errors).to be_empty
    end

    it "Parses zero-padded month and day as base-10 integers, not octal" do
      create(:event_type, name: "Birthday")
      csv = csv_file(<<~CSV)
        First name,Last name,Event type,Event title,Event date
        James,Hetfield,Birthday,James's Birthday,1963-08-09
      CSV

      ImportService.new(user, csv).import

      event = Event.find_by(title: "James's Birthday")
      expect(event.month).to eq(8)
      expect(event.day).to eq(9)
    end

    it "Finds an existing person instead of creating a duplicate" do
      create(:event_type, name: "Birthday")
      create(:person, user: user, first_name: "James", last_name: "Hetfield")
      csv = csv_file(<<~CSV)
        First name,Last name,Event type,Event title,Event date
        James,Hetfield,Birthday,James's Birthday,1963-08-03
      CSV

      expect {
        ImportService.new(user, csv).import
      }.not_to change(Person, :count)
    end

    it "Adds the person to an existing event instead of creating a duplicate" do
      birthday = create(:event_type, name: "Birthday")
      create(:event, user: user, event_type: birthday, title: "James's Birthday", day: 3, month: 8, year: 1963)
      csv = csv_file(<<~CSV)
        First name,Last name,Event type,Event title,Event date
        James,Hetfield,Birthday,James's Birthday,1963-08-03
      CSV

      expect {
        ImportService.new(user, csv).import
      }.not_to change(Event, :count)

      expect(Event.find_by(title: "James's Birthday").people.map(&:first_name)).to include("James")
    end

    it "Assigns current_user as owner of all created records" do
      create(:event_type, name: "Birthday")
      csv = csv_file(<<~CSV)
        First name,Last name,Event type,Event title,Event date
        James,Hetfield,Birthday,James's Birthday,1963-08-03
      CSV

      ImportService.new(user, csv).import

      expect(Person.find_by(first_name: "James").user).to eq(user)
      expect(Event.find_by(title: "James's Birthday").user).to eq(user)
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Refuses a person-only row naming another user's person, leaving that person alone" do
      chris = create(:user, :content_creator, first_name: "Chris", last_name: "Content Creator")
      chris_kirk = create(:person, :restricted, user: chris, first_name: "Kirk", last_name: "Hammett")
      csv = csv_file(<<~CSV)
        First name,Last name,Event type,Event title,Event date
        Kirk,Hammett,,,
      CSV

      result = ImportService.new(user, csv).import

      expect(result.errors).to eq([ { row: 2, message: "Kirk Hammett belongs to another user, so this row wasn't imported" } ])
      expect(Person.where(first_name: "Kirk")).to eq([ chris_kirk ])
    end

    it "Still refuses a row with an event title but no event type" do
      csv = csv_file(<<~CSV)
        First name,Last name,Event type,Event title,Event date
        James,Hetfield,,James's Birthday,1963-08-03
      CSV

      result = ImportService.new(user, csv).import

      expect(result.failed_count).to eq(1)
      expect(result.errors.first[:message]).to eq("Unknown event type ''")
      expect(Person.where(first_name: "James")).to be_empty
    end

    # Q6 Option A: an import writes only to the importer's own records.
    it "Doesn't add the importer's person to another user's event with the same title" do
      birthday = create(:event_type, name: "Birthday")
      chris = create(:user, :content_creator, first_name: "Chris", last_name: "Content Creator")
      chris_event = create(:event, :restricted, user: chris, event_type: birthday, title: "James's Birthday",
                           day: 3, month: 8, year: 1963)
      chris_people = chris_event.people.to_a
      csv = csv_file(<<~CSV)
        First name,Last name,Event type,Event title,Event date
        James,Hetfield,Birthday,James's Birthday,1963-08-03
      CSV

      result = ImportService.new(user, csv).import

      expect(result.failed_count).to eq(1)
      expect(result.errors.first[:message]).to eq("An event called 'James's Birthday' belongs to another user, so this row wasn't imported")
      expect(chris_event.reload.people).to match_array(chris_people)
    end

    # Full names are unique across the site, so the row is refused, saying why, rather than reusing Chris's person.
    it "Refuses a row naming another user's person, leaving that person and the event list alone" do
      create(:event_type, name: "Birthday")
      chris = create(:user, :content_creator, first_name: "Chris", last_name: "Content Creator")
      chris_james = create(:person, :restricted, user: chris, first_name: "James", last_name: "Hetfield")
      csv = csv_file(<<~CSV)
        First name,Last name,Event type,Event title,Event date
        James,Hetfield,Birthday,James's Birthday,1963-08-03
      CSV

      result = ImportService.new(user, csv).import

      expect(result.errors).to eq([ { row: 2, message: "James Hetfield belongs to another user, so this row wasn't imported" } ])
      expect(Event.find_by(title: "James's Birthday")).to be_nil
      expect(chris_james.reload.events).to be_empty
    end

    it "Produces a failed row with a meaningful message for an unknown event type" do
      csv = csv_file(<<~CSV)
        First name,Last name,Event type,Event title,Event date
        Kirk,Hammett,MadeUpType,Kirk's Mystery Event,1962-11-18
      CSV

      result = ImportService.new(user, csv).import

      expect(result.imported_count).to eq(0)
      expect(result.failed_count).to eq(1)
      expect(result.errors.first[:row]).to eq(2)
      expect(result.errors.first[:message]).to include("MadeUpType")
    end

    it "Produces a failed row for an invalid date such as Feb 30" do
      create(:event_type, name: "Birthday")
      csv = csv_file(<<~CSV)
        First name,Last name,Event type,Event title,Event date
        James,Hetfield,Birthday,James's Birthday,1963-02-30
      CSV

      result = ImportService.new(user, csv).import

      expect(result.imported_count).to eq(0)
      expect(result.failed_count).to eq(1)
    end

    it "Produces a failed row for a blank first name" do
      create(:event_type, name: "Birthday")
      csv = csv_file(<<~CSV)
        First name,Last name,Event type,Event title,Event date
        ,Hetfield,Birthday,James's Birthday,1963-08-03
      CSV

      result = ImportService.new(user, csv).import

      expect(result.imported_count).to eq(0)
      expect(result.failed_count).to eq(1)
    end
  end

  # 3) Alternative Paths ───────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Finds the importer's own person on a person-only row, creating nothing" do
      create(:person, user: user, first_name: "Kirk", last_name: "Hammett")
      csv = csv_file(<<~CSV)
        First name,Last name,Event type,Event title,Event date
        Kirk,Hammett,,,
      CSV

      result = nil
      expect { result = ImportService.new(user, csv).import }.not_to change(Person, :count)
      expect(result).to have_attributes(imported_count: 1, failed_count: 0)
    end

    it "Imports successfully with a blank year, storing year as nil" do
      create(:event_type, name: "Birthday")
      csv = csv_file(<<~CSV)
        First name,Last name,Event type,Event title,Event date
        James,Hetfield,Birthday,James's Birthday,-08-03
      CSV

      result = ImportService.new(user, csv).import

      expect(result.imported_count).to eq(1)
      event = Event.find_by(title: "James's Birthday")
      expect(event.year).to be_nil
      expect(event.month).to eq(8)
      expect(event.day).to eq(3)
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Runs each row in its own transaction so one failure doesn't roll back others" do
      create(:event_type, name: "Birthday")
      csv = csv_file(<<~CSV)
        First name,Last name,Event type,Event title,Event date
        James,Hetfield,Birthday,James's Birthday,1963-08-03
        Kirk,Hammett,MadeUpType,Kirk's Mystery Event,1962-11-18
      CSV

      result = ImportService.new(user, csv).import

      expect(result.imported_count).to eq(1)
      expect(result.failed_count).to eq(1)
      expect(Person.find_by(first_name: "James")).to be_present
    end

    it "Returns 0 imported and 0 failed for a headers-only CSV" do
      csv = csv_file(<<~CSV)
        First name,Last name,Event type,Event title,Event date
      CSV

      result = ImportService.new(user, csv).import

      expect(result.imported_count).to eq(0)
      expect(result.failed_count).to eq(0)
    end
  end
end
