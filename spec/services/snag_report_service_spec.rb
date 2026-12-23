# spec/services/snag_report_service_spec.rb
require "rails_helper"

# Snag Block 6: Claude Code (or Nik) reports a snag from the terminal (Snag_App.md, Q-B4 and Q-B5). The
# reporter is the first System Admin unless an email is given; nothing is saved when anything is wrong.
RSpec.describe SnagReportService do
  let!(:sam) { create(:user, :system_admin) }
  let(:adam) { create(:user, :admin) }

  def report(**overrides)
    described_class.call(summary: "The Save button does nothing", description: "I pressed Save.", app: "recipes",
                         **overrides)
  end

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Reports a New, Medium Bug from Claude Code, with the first System Admin as the reporter" do
      snag = report

      expect(snag).to be_persisted
      expect(snag).to have_attributes(user: sam, source: "claude_code", status: "new", priority: "medium",
                                      kind: "bug", app: "recipes", summary: "The Save button does nothing")
      expect(snag.description.to_plain_text).to eq("I pressed Save.")
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Refuses an unknown App and saves nothing" do
      expect { report(app: "gallery") }
        .to raise_error(SnagReportService::Error, /App is not included in the list/)
      expect(Snag.count).to eq(0)
    end

    it "Refuses a blank Summary and names it" do
      expect { report(summary: " ") }
        .to raise_error(SnagReportService::Error, /Summary can't be blank/)
      expect(Snag.count).to eq(0)
    end

    it "Refuses a blank Description and names it" do
      expect { report(description: "") }
        .to raise_error(SnagReportService::Error, /Description can't be blank/)
      expect(Snag.count).to eq(0)
    end

    it "Refuses when there is no System Admin and no reporter email" do
      sam.destroy!

      expect { report }.to raise_error(SnagReportService::Error, /No reporter/)
      expect(Snag.count).to eq(0)
    end

    it "Refuses a Type it doesn't know" do
      expect { report(kind: "feature") }.to raise_error(SnagReportService::Error, /Type is not included in the list/)
      expect(Snag.count).to eq(0)
    end

    it "Refuses a reporter email nobody has" do
      expect { report(reporter_email: "nobody@example.com") }
        .to raise_error(SnagReportService::Error, /No user with the email nobody@example.com/)
      expect(Snag.count).to eq(0)
    end
  end

  # 3) Alternative Paths ──────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Uses the reporter email when given" do
      expect(report(reporter_email: " #{adam.email_address.upcase} ").user).to eq(adam)
    end

    it "Takes the Type and keeps the description's paragraphs" do
      snag = report(kind: "new_feature", description: "First paragraph.\n\nSecond paragraph.")

      expect(snag.kind).to eq("new_feature")
      expect(snag.description.body.to_html.scan("<div>").size).to eq(2)
      expect(snag.description.to_plain_text).to include("First paragraph.", "Second paragraph.")
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Saves a ToDo key when given one, and none by default (Snag #109)" do
      create(:user, :system_admin)
      keyed = described_class.call(summary: "Keyed one.", description: "A body.", app: "snag", todo_key: "k1")
      plain = described_class.call(summary: "Plain one.", description: "A body.", app: "snag")
      expect([ keyed.todo_key, plain.todo_key ]).to eq([ "k1", nil ])
    end

    it "Takes the first System Admin when there are several" do
      create(:user, :system_admin)

      expect(report.user).to eq(sam)
    end

    it "Refuses a Summary over 120 characters rather than cutting it" do
      expect { report(summary: "a" * 121) }
        .to raise_error(SnagReportService::Error, /Summary is too long/)
      expect(Snag.count).to eq(0)
    end

    it "Escapes HTML in the description" do
      snag = report(description: "<script>alert(1)</script>")

      expect(snag.description.body.to_html).not_to include("<script>")
      expect(snag.description.to_plain_text).to include("<script>alert(1)</script>")
    end
  end
end
