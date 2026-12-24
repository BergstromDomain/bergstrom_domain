# spec/config/production_mail_spec.rb
require "rails_helper"

# Production can't boot inside the suite, so its mail settings are checked in the file itself
# (Sign-up Block 5). Comments are stripped first, so a commented-out example doesn't count.
RSpec.describe "Production mail settings" do
  def settings_of(environment)
    # Drops whole-line comments and trailing " # ..." comments; a "#{...}" inside a string is kept.
    Rails.root.join("config/environments/#{environment}.rb").read.lines
         .reject { |line| line.strip.start_with?("#") }
         .map { |line| line.sub(/\s+#\s.*$/, "") }.join
  end

  let(:production) { settings_of("production") }

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Sends production mail through Postmark, with the API token from the credentials" do
      expect(production).to include("config.action_mailer.delivery_method = :postmark")
      expect(production).to include("api_token: Rails.application.credentials.dig(:postmark, :api_token)")
      expect(production.scan("postmark_settings").size).to eq(1)
      expect(production).not_to match(/api_token:\s*["']/)
    end

    it "Points the links in production emails at bergstromdomain.com over HTTPS" do
      url_options = production[/config\.action_mailer\.default_url_options = \{[^}]*\}/]
      expect(url_options).to match(/host: "bergstromdomain\.com"/)
      expect(url_options).to match(/protocol: "https"/)
    end

    it "Raises when a production email can't be sent, so its job fails visibly" do
      expect(production).to include("config.action_mailer.raise_delivery_errors = true")
    end

    it "Refuses to start production without the Postmark API token (Snag #133)" do
      expect(production).to match(/config\.after_initialize\s*(\{|do)\s*RequiredCredentials\.check!\(Rails\.application\.credentials\)/)
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Leaves no SMTP settings and no example.com host in production" do
      expect(production).not_to include("smtp_settings")
      expect(production).not_to include("example.com")
    end

    it "Keeps a production credentials key out of git" do
      ignored = system("git", "check-ignore", "-q", "config/credentials/production.key", chdir: Rails.root.to_s)
      expect(ignored).to be(true)
    end

    it "Doesn't deliver through Postmark in development or test" do
      expect(settings_of("development")).to include("config.action_mailer.delivery_method = :letter_opener_web")
      expect(settings_of("test")).to include("config.action_mailer.delivery_method = :test")
    end

    it "Doesn't require the Postmark token in development or test, which have no production credentials" do
      expect(settings_of("development")).not_to include("RequiredCredentials")
      expect(settings_of("test")).not_to include("RequiredCredentials")
    end
  end

  # 3) Alternative Paths ───────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Bundles postmark-rails for production (in no development or test group)" do
      spec = Bundler.definition.dependencies.find { |dependency| dependency.name == "postmark-rails" }
      expect(spec).to be_present
      expect(spec.groups).to eq([ :default ])
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Keeps a setting whole when its line has a \"\#{...}\" or a trailing comment" do
      code = 'x = "a\#{b}c" # note'
      stripped = code.lines.reject { |line| line.strip.start_with?("#") }.map { |line| line.sub(/\s+#\s.*$/, "") }.join
      expect(stripped).to eq('x = "a\#{b}c"')
    end
  end
end
