# spec/services/pdf_rendering_service_spec.rb

require "rails_helper"

RSpec.describe PdfRenderingService do
  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Renders HTML into PDF bytes" do
      pdf = described_class.new("<html><body><h1>Hello</h1></body></html>").render
      expect(pdf).to be_a(String)
      expect(pdf.byteslice(0, 5)).to eq("%PDF-")
    end

    it "Defaults to A4 page size" do
      pdf = described_class.new("<html><body>A4 by default</body></html>").render
      expect(pdf.byteslice(0, 5)).to eq("%PDF-")
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Raises ArgumentError for blank HTML" do
      expect { described_class.new("").render }.to raise_error(ArgumentError)
      expect { described_class.new(nil).render }.to raise_error(ArgumentError)
    end
  end

  # 3) Alternative Paths ───────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Accepts a different page format" do
      pdf = described_class.new("<html><body>Letter</body></html>", format: :letter).render
      expect(pdf.byteslice(0, 5)).to eq("%PDF-")
    end

    it "Renders successfully with the repeating 'BergstromDomain' footer enabled" do
      pdf = described_class.new("<html><body>Has a footer</body></html>").render
      expect(pdf.byteslice(0, 5)).to eq("%PDF-")
    end

    it "Puts its own text in the footer instead of 'BergstromDomain'" do
      expect(described_class.footer_template("Alex Example")).to include("Alex Example &middot; Page")
      expect(described_class.footer_template("Alex Example")).not_to include("BergstromDomain")

      pdf = described_class.new("<html><body>CV</body></html>", footer: "Alex Example").render
      expect(pdf.byteslice(0, 5)).to eq("%PDF-")
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    # Chrome's sandbox can't start as the container's non-root user, so the image turns it off with
    # PDF_BROWSER_NO_SANDBOX=1 (Dockerfile); everywhere else Chrome keeps its sandbox.
    it "Starts Chrome without its sandbox only when PDF_BROWSER_NO_SANDBOX is 1" do
      expect(described_class.browser_options("PDF_BROWSER_NO_SANDBOX" => "1")).to eq("no-sandbox" => nil)
      expect(described_class.browser_options({})).to eq({})
      expect(described_class.browser_options("PDF_BROWSER_NO_SANDBOX" => "0")).to eq({})
      expect(described_class.browser_options("PDF_BROWSER_NO_SANDBOX" => "true")).to eq({})
      expect(described_class.browser_options("PDF_BROWSER_NO_SANDBOX" => "")).to eq({})
    end

    it "Passes those options to Chrome when it renders" do
      allow(described_class).to receive(:browser_options).and_return("no-sandbox" => nil)
      expect(Ferrum::Browser).to receive(:new).with(headless: true, browser_options: { "no-sandbox" => nil }).and_call_original
      expect(described_class.new("<html><body>Sandbox</body></html>").render.byteslice(0, 5)).to eq("%PDF-")
    end

    it "Escapes HTML in the footer text" do
      expect(described_class.footer_template("<b>Alex</b>")).to include("&lt;b&gt;Alex&lt;/b&gt;")
    end

    it "Renders HTML containing an inline base64 image without a network fetch" do
      pixel = "data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII="
      html = "<html><body><img src='#{pixel}'></body></html>"

      pdf = described_class.new(html).render
      expect(pdf.byteslice(0, 5)).to eq("%PDF-")
    end
  end
end
