# lib/required_credentials.rb
# Production refuses to start without the credentials it can't work without (Snag #133). Without
# postmark.api_token every email (sign-up verification, password reset, the System Admin notice)
# fails in a background job while the user is told to check their inbox. Called from
# config/environments/production.rb after initialisation.
#
# The asset build in the Dockerfile boots the app with SECRET_KEY_BASE_DUMMY=1 and no credentials,
# so the check is skipped there, and only for exactly that value. A deploy before the credential exists fails on purpose: add it
# first (runbook in BergstromDomain_Feature_Sign_Up_Verification.md, Block 5).
module RequiredCredentials
  class Missing < StandardError; end

  KEYS = [ %i[postmark api_token] ].freeze
  RUNBOOK_PATH = "docs/context-prompts/active/BergstromDomain_Feature_Sign_Up_Verification.md"
  RUNBOOK = "#{RUNBOOK_PATH} (Block 5)"

  def self.check!(credentials, env: ENV)
    return if env["SECRET_KEY_BASE_DUMMY"] == "1" # the asset build only (Snag #152)

    missing = KEYS.reject { |path| credentials.dig(*path).present? }
    return if missing.empty?

    raise Missing, "Production won't start without #{missing.map { |path| path.join('.') }.join(', ')} " \
                   "in the production credentials. Add it first: see #{RUNBOOK}. If it is there, the credentials " \
                   "couldn't be decrypted: check RAILS_MASTER_KEY."
  end
end
