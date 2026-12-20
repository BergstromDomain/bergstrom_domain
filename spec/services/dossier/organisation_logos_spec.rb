# spec/services/dossier/organisation_logos_spec.rb

require "rails_helper"

RSpec.describe Dossier::OrganisationLogos do
  let(:dir) { Pathname(Dir.mktmpdir) }
  let!(:qst) { create(:dossier_organisation, name: "Queensland State Trustee", abbreviation: "QST") }

  after { FileUtils.rm_rf(dir) }

  def logo(name) = FileUtils.cp(file_fixture(name.end_with?(".png") ? "test_image.png" : "test_image.jpg"), dir.join(name))
  def run(dry_run: false) = described_class.new(dir).run!(dry_run: dry_run)

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Attaches a logo named after the Organisation, or its abbreviation" do
      ashvale = create(:dossier_organisation, name: "Ashvale Energy")
      logo("Ashvale Energy.png")
      logo("QST.jpg")

      expect(run).to eq([ "Attached: Ashvale Energy.png → Ashvale Energy", "Attached: QST.jpg → Queensland State Trustee" ])
      expect([ ashvale.reload.logo, qst.reload.logo ]).to all(be_attached)
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Leaves an Organisation that already has a logo" do
      qst.logo.attach(file_fixture("test_image.png"))
      logo("QST.jpg")

      expect(run).to eq([ "Skipped, already has a logo: QST.jpg → Queensland State Trustee" ])
      expect(qst.reload.logo.filename.to_s).to eq("test_image.png")
    end

    it "Reports a file matching nobody, and one that isn't a JPEG, PNG or WebP" do
      logo("Nobody.jpg")
      dir.join("QST.svg").write("<svg xmlns='http://www.w3.org/2000/svg'/>")

      expect(run).to eq([ "No match: Nobody.jpg", "Not a JPEG, PNG or WebP: QST.svg" ])
      expect(qst.reload.logo).not_to be_attached
    end
  end

  # 3) Alternative Paths ───────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Saves nothing on a dry run, reporting what it would do" do
      logo("QST.jpg")

      expect(run(dry_run: true)).to eq([ "Attached: QST.jpg → Queensland State Trustee" ])
      expect(qst.reload.logo).not_to be_attached
    end

    it "Matches in any case, with Swedish letters" do
      kth = create(:dossier_organisation, name: "Kungliga Tekniska Högskolan")
      logo("KUNGLIGA TEKNISKA HÖGSKOLAN.png")
      run

      expect(kth.reload.logo).to be_attached
    end

    it "Ignores a trailing \"logo\", underscores, hyphens and spacing in the file name" do
      peakpoint = create(:dossier_organisation, name: "PeakpointQM")
      ember  = create(:dossier_organisation, name: "Ember Digital")
      logo("Peakpoint_QM_logo.jpeg")
      logo("Ember_Digital-Logo.png")
      logo("QST logo.jpg")

      expect(run).to eq([ "Attached: Ember_Digital-Logo.png → Ember Digital",
                          "Attached: Peakpoint_QM_logo.jpeg → PeakpointQM",
                          "Attached: QST logo.jpg → Queensland State Trustee" ])
      expect([ peakpoint.reload.logo, ember.reload.logo, qst.reload.logo ]).to all(be_attached)
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Leaves a file two Organisations match as ambiguous" do
      create(:dossier_organisation, name: "QST")
      logo("qst.jpg")

      expect(run).to eq([ "Ambiguous, matches QST and Queensland State Trustee: qst.jpg" ])
    end

    it "Ignores hidden files and folders" do
      dir.join(".DS_Store").write("x")
      dir.join("old").mkdir

      expect(run).to eq([])
    end
  end
end
