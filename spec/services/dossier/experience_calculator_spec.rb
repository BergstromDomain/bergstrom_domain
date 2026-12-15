# spec/services/dossier/experience_calculator_spec.rb
require "rails_helper"

RSpec.describe Dossier::ExperienceCalculator do
  let(:user)       { create(:user, :content_creator) }
  let(:today)      { Date.new(2026, 11, 3) }
  let(:engagement) { create(:dossier_engagement, user: user, start_month: "2015-01", end_month: "2022-12") }

  def assignment(from, to, engagement: self.engagement, **stack)
    create(:dossier_assignment, engagement: engagement, start_month: from, end_month: to, **stack)
  end

  def tools(text) = { test_tools_na: false, test_tools_text: text }

  def calculator = described_class.new(user, today: today)
  def experience(name) = calculator.for_skill(Dossier::Skill.find_by!(name: name))

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Counts a Skill's years as the union of its Assignments' dates, not the sum" do
      assignment("2015-01", "2016-12", **tools("Jira"))
      assignment("2016-07", "2018-06", **tools("Jira")) # overlaps the first by six months

      jira = experience("Jira")
      expect(jira.months).to eq(42)
      expect(jira.duration).to eq("3+ years")
      expect(jira.assignments.size).to eq(2)
      expect(jira.last_used).to eq("Jun 2018")
    end

    it "Totals the career from permanent jobs whole, contracts by their Assignments, and On Assignments without bench" do
      permanent = create(:dossier_employment_type, :permanent)
      job = create(:dossier_engagement, user: user, employment_type: permanent, start_month: "2023-01", end_month: "2023-12")
      job.assignments.sole.update!(start_month: "2023-01", end_month: "2023-06")
      assignment("2015-01", "2016-12") # the contract: 2015–2022, but on an Assignment only for two years
      later = create(:dossier_engagement, user: user, start_month: "2024-01", end_month: "")
      assignment("2024-01", "", engagement: later)

      totals = calculator.totals
      expect(totals.career_months).to eq(24 + 12 + 34)      # Assignment, the whole permanent year, Jan 2024 – today (3 Nov 2026)
      expect(totals.assignment_months).to eq(24 + 6 + 34)
      expect(totals.personal_months).to be_nil
      expect([ totals.career, totals.on_assignments ]).to eq([ "5+ years", "5+ years" ])
    end

    it "Slices by Client, Industry and Role from Assignment dates, most years first" do
      mining = create(:dossier_industry, name: "Mining")
      plotlogic = create(:dossier_organisation, name: "Plotlogic", industry: mining)
      lead = create(:dossier_role, name: "Test Lead")
      assignment("2015-01", "2016-12", client: plotlogic, role: lead)
      assignment("2017-01", "2017-06", client: plotlogic, role: create(:dossier_role, name: "Test Manager"))
      longest = assignment("2018-01", "2022-12", role: lead)

      clients = calculator.slice(:client)
      expect(clients.map(&:label)).to eq([ longest.client.name, "Plotlogic" ])
      expect(clients.last).to have_attributes(key: plotlogic, months: 30, assignment_count: 2, date_range: "Jan 2015 – Jun 2017")
      expect(calculator.slice(:role).map { |row| [ row.label, row.months ] }).to eq([ [ "Test Lead", 84 ], [ "Test Manager", 6 ] ])
      expect(calculator.slice(:industry).find { |row| row.key == mining }.duration).to eq("2+ years")
    end

    it "Slices by Employer and Employment Type as the career counts them" do
      permanent = create(:dossier_employment_type, :permanent, name: "Permanent Employment")
      create(:dossier_engagement, user: user, employer: engagement.employer, employment_type: permanent,
                                  start_month: "2023-01", end_month: "2023-12")
      assignment("2015-01", "2016-12")

      employer = calculator.slice(:employer).sole
      expect(employer).to have_attributes(key: engagement.employer, months: 36, assignment_count: 2,
                                          date_range: "Jan 2015 – Dec 2023")
      expect(calculator.slice(:employment_type).map { |row| [ row.label, row.months ] })
        .to eq([ [ engagement.employment_type.name, 24 ], [ "Permanent Employment", 12 ] ])
    end

    it "Lists every Skill used, most years first" do
      assignment("2015-01", "2016-12", **tools("Jira, Excel"))
      assignment("2017-01", "2017-03", **tools("Jira"))

      expect(calculator.skills.map { |e| e.skill.name }).to eq(%w[Jira Excel])
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Leaves out other users' Assignments" do
      other = create(:dossier_engagement, start_month: "2015-01", end_month: "2022-12")
      assignment("2015-01", "2022-12", engagement: other, **tools("Jira"))

      expect(calculator.skills).to be_empty
    end

    it "Gives no totals or slices without Engagements" do
      expect(calculator.totals).to have_attributes(career_months: nil, assignment_months: nil, career: "—")
      expect(calculator.slice(:client)).to eq([])
    end

    it "Rejects an unknown slice" do
      expect { calculator.slice(:salary) }.to raise_error(ArgumentError, /Unknown slice/)
    end

    it "Leaves out deleted Engagements and deleted Achievements" do
      assignment("2015-01", "2016-12", **tools("Jira"))
      engagement.soft_delete!
      kept = create(:dossier_engagement, user: user, start_month: "2023-01", end_month: "2023-12")
      create(:dossier_achievement, assignment: assignment("2023-01", "2023-12", engagement: kept), skills_text: "Selenium")
        .soft_delete!

      expect(calculator.skills).to be_empty
    end
  end

  # 3) Alternative Paths ──────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Counts a Skill's versions towards its own years, each version keeping its own" do
      windows = create(:dossier_skill, name: "Windows")
      create(:dossier_skill, name: "Windows XP", parent: windows)
      create(:dossier_skill, name: "Windows Vista", parent: windows)
      assignment("2015-01", "2016-12", operating_systems_na: false, operating_systems_text: "Windows XP")
      assignment("2016-07", "2017-12", operating_systems_na: false, operating_systems_text: "Windows Vista, Windows")

      expect(experience("Windows").months).to eq(36)
      expect(experience("Windows").assignments.size).to eq(2)
      expect(experience("Windows XP").months).to eq(24)
      expect(experience("Windows Vista").months).to eq(18)
      expect(experience("Windows XP").first_on).to eq(Date.new(2015, 1, 1))
    end

    it "Counts a Skill tagged only on an Achievement over that Achievement's Assignment" do
      create(:dossier_achievement, assignment: assignment("2016-07", "2018-06"), skills_text: "Selenium")

      selenium = experience("Selenium")
      expect(selenium.duration).to eq("2+ years")
      expect(selenium.slots.keys).to eq([ :achievement ])
      expect(selenium.achievements.map(&:text)).to eq([ Dossier::Achievement.sole.text ])
    end

    it "Groups the Assignments by Tech Stack list, one Assignment in two lists" do
      used_twice = assignment("2015-01", "2016-12", **tools("Excel"), other_tools_na: false, other_tools_text: "Excel")

      excel = experience("Excel")
      expect(excel.slots).to eq(test_tool: [ used_twice ], other_tool: [ used_twice ])
      expect(excel.assignments).to eq([ used_twice ])
      expect(excel.months).to eq(24)
    end

    it "Counts personal projects' time apart from professional years" do
      hobby = create(:dossier_engagement, :personal, user: user, start_month: "2016-01", end_month: "2019-12")
      assignment("2015-01", "2016-12", **tools("Jira, Rails"))
      assignment("2016-01", "2019-12", engagement: hobby, **tools("Rails, Sass"))

      rails = experience("Rails")
      expect([ rails.duration, rails.personal_duration ]).to eq([ "2+ years", "4+ years" ])
      expect(rails.last_used).to eq("Dec 2019")
      sass = experience("Sass")
      expect([ sass.months, sass.personal_duration ]).to eq([ nil, "4+ years" ])
      expect(experience("Jira").personal_months).to be_nil
      # Professional years sort first (Sass's 4 personal years come last);
      # personal years break the Jira/Rails tie.
      expect(calculator.skills.map { |e| e.skill.name }).to eq(%w[Rails Jira Sass])
    end

    it "Lists Training with a Skill but never adds it to years" do
      assignment("2015-01", "2016-12", **tools("Jira"))
      course = create(:dossier_credential, user: user, skills_text: "Jira, Excel VBA")

      jira = experience("Jira")
      expect(jira.training).to eq([ course ])
      expect(jira.duration).to eq("2+ years")
      vba = experience("Excel VBA")
      expect([ vba.duration, vba.personal_duration, vba.last_used, vba.assignments ]).to eq([ nil, nil, "—", [] ])
      expect(vba).not_to be_current
    end

    it "Shows a current Assignment as last used Present, counted up to today" do
      current = create(:dossier_engagement, :current, user: user, start_month: "2026-05")
      assignment("2026-05", "", engagement: current, **tools("Jira"))

      jira = experience("Jira")
      expect(jira.last_used).to eq("Present")
      expect(jira.duration).to eq("6 months")
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Leaves career breaks out of every total and slice" do
      assignment("2015-01", "2016-12")
      time_off = create(:dossier_engagement, :career_break, user: user, start_month: "2023-01", end_month: "2023-07")
      hobby = create(:dossier_engagement, :personal, user: user, start_month: "2020-01", end_month: "2020-06")
      assignment("2020-01", "2020-06", engagement: hobby)

      expect(calculator.totals).to have_attributes(career_months: 24, personal_months: 6)
      expect(calculator.slice(:employer).map(&:key)).to eq([ engagement.employer ])
      expect(calculator.slice(:employment_type).map(&:key)).not_to include(time_off.employment_type)
    end

    it "Keeps personal projects out of the professional totals and slices" do
      assignment("2015-01", "2016-12")
      hobby = create(:dossier_engagement, :personal, user: user, start_month: "2020-01", end_month: "2020-12")
      assignment("2020-01", "2020-12", engagement: hobby)

      expect(calculator.totals).to have_attributes(career_months: 24, assignment_months: 24, personal_months: 12,
                                                   personal: "1+ year")
      expect(calculator.slice(:employer).map(&:key)).to eq([ engagement.employer ])
      expect(calculator.slice(:client).size).to eq(1)
    end

    it "Lists Assignments without a Role, or a Client without an Industry, under No Role / No Industry" do
      assignment("2015-01", "2016-12", role: nil)

      expect(calculator.slice(:role).sole).to have_attributes(key: nil, label: "No Role", months: 24)
      expect(calculator.slice(:industry).sole).to have_attributes(key: nil, label: "No Industry")
    end

    it "Counts a contract without Assignments whole" do
      engagement # 2015–2022, no Assignments

      expect(calculator.totals.career_months).to eq(96)
      expect(calculator.slice(:employer).sole).to have_attributes(months: 96, assignment_count: 0)
    end

    it "Finds one row by its record" do
      assignment("2015-01", "2016-12")
      expect(calculator.experience_for(:employer, engagement.employer).months).to eq(24)
      expect(calculator.experience_for(:client, engagement.employer)).to be_nil
    end

    it "Returns nil for a Skill the user hasn't used" do
      expect(calculator.for_skill(create(:dossier_skill))).to be_nil
    end

    it "Says Under a month for a Skill used for days" do
      assignment("2015-01", "2015-01", **tools("Jira"), end_day: "10", start_day: "1")

      expect(experience("Jira").duration).to eq("Under a month")
    end
  end
end
