# spec/jobs/mail_delivery_job_spec.rb
require "rails_helper"

# Every deliver_later goes through MailDeliveryJob (config.action_mailer.delivery_job). A temporary
# Postmark or network error is retried with a growing wait; a permanent one (a bad address, a wrong
# API token) fails at once into Solid Queue's failed jobs, since trying again can't fix it (Snag #134).
RSpec.describe MailDeliveryJob, type: :job do
  include ActiveJob::TestHelper

  let(:pat) { create(:user, :pending) } # Pat Pending, waiting for the verification email

  # The test adapter for this file only, put back afterwards so no later spec inherits it.
  around do |example|
    adapter = ActiveJob::Base.queue_adapter
    ActiveJob::Base.queue_adapter = :test
    example.run
  ensure
    ActiveJob::Base.queue_adapter = adapter
  end

  def deliver_raising(error)
    allow_any_instance_of(Mail::Message).to receive(:deliver).and_raise(error)
    described_class.perform_now("UserMailer", "verify_email", "deliver_now", args: [ pat ])
  end

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Is the job deliver_later enqueues for every mailer" do
      expect { UserMailer.verify_email(pat).deliver_later }.to have_enqueued_job(described_class)
    end

    it "Delivers the email when nothing goes wrong" do
      expect { described_class.perform_now("UserMailer", "verify_email", "deliver_now", args: [ pat ]) }
        .to change { ActionMailer::Base.deliveries.size }.by(1)
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Doesn't retry an address Postmark refuses: it fails straight away" do
      error = Postmark::InvalidEmailRequestError.new(300, "Invalid 'To' address", { "ErrorCode" => 300 })

      expect { deliver_raising(error) }.to raise_error(Postmark::InvalidEmailRequestError)
      expect(enqueued_jobs).to be_empty
    end

    # Postmark raises UnexpectedHttpResponseError for every status it has no class for, 4xx included:
    # only 429 and 5xx are worth another try.
    { 400 => "Bad Request", 403 => "Forbidden", 404 => "Not Found", 413 => "Payload Too Large", 499 => "Client Closed Request" }.each do |status, text|
      it "Doesn't retry Postmark answering #{status} (#{text}): it fails straight away" do
        error = Postmark::UnexpectedHttpResponseError.new(status, text, {})

        expect { deliver_raising(error) }.to raise_error(Postmark::UnexpectedHttpResponseError)
        expect(enqueued_jobs).to be_empty
      end
    end

    it "Doesn't retry a wrong API token: it fails straight away" do
      error = Postmark::InvalidApiKeyError.new(10, "Bad or missing server or user API token", { "ErrorCode" => 10 })

      expect { deliver_raising(error) }.to raise_error(Postmark::InvalidApiKeyError)
      expect(enqueued_jobs).to be_empty
    end
  end

  # 3) Alternative Paths ──────────────────────────────────────────────────────
  describe "Alternative Paths" do
    {
      "a Postmark timeout" => Postmark::TimeoutError.new(Timeout::Error.new("execution expired")),
      "a broken HTTP response" => Postmark::HttpClientError.new("wrong status line"),
      "a Postmark server error" => Postmark::InternalServerError.new(500, "Internal Server Error", {}),
      "a refused connection" => Errno::ECONNREFUSED.new,
      "a reset connection" => Errno::ECONNRESET.new,
      "a DNS failure" => SocketError.new("getaddrinfo: Temporary failure in name resolution"),
      "a TLS error" => OpenSSL::SSL::SSLError.new("SSL_connect returned=1"),
      "an unreachable host" => Errno::EHOSTUNREACH.new,
      "an unreachable network" => Errno::ENETUNREACH.new,
      "a connection timeout" => Errno::ETIMEDOUT.new,
      "a connection closed mid-request" => EOFError.new("end of file reached"),
      "a broken pipe" => Errno::EPIPE.new,
      "Postmark saying 503 (unavailable)" => Postmark::UnexpectedHttpResponseError.new(503, "Service Unavailable", {}),
      "Postmark saying 502 (bad gateway)" => Postmark::UnexpectedHttpResponseError.new(502, "Bad Gateway", {}),
      "Postmark saying 429 (too many requests)" => Postmark::UnexpectedHttpResponseError.new(429, "Too Many Requests", {})
    }.each do |name, error|
      it "Retries the email later after #{name}" do
        expect { deliver_raising(error) }.not_to raise_error
        expect(described_class).to have_been_enqueued.with("UserMailer", "verify_email", "deliver_now", args: [ pat ])
      end
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    # Runs the next enqueued copy the way a worker would (retry_on counts attempts per error in the
    # serialized job, so each retry has to be run from what was enqueued).
    def run_next_enqueued
      ActiveJob::Base.execute(enqueued_jobs.shift.select { |key, _| key.is_a?(String) })
    end

    it "Retries 4 times, then gives up on the 5th attempt, so the email ends in the failed jobs" do
      allow_any_instance_of(Mail::Message).to receive(:deliver).and_raise(Postmark::TimeoutError.new(Timeout::Error.new("x")))
      described_class.perform_later("UserMailer", "verify_email", "deliver_now", args: [ pat ])

      4.times { |n| expect { run_next_enqueued }.not_to raise_error, "attempt #{n + 1} should be retried" }
      expect { run_next_enqueued }.to raise_error(Postmark::TimeoutError)
      expect(enqueued_jobs).to be_empty
    end

    it "Fails a 503 that never clears with an error naming the status, which is what Background Jobs shows" do
      allow_any_instance_of(Mail::Message).to receive(:deliver)
        .and_raise(Postmark::UnexpectedHttpResponseError.new(503, "Service Unavailable", {}))
      described_class.perform_later("UserMailer", "verify_email", "deliver_now", args: [ pat ])

      4.times { run_next_enqueued }
      expect { run_next_enqueued }.to raise_error(MailDeliveryJob::TemporaryResponseError, /Postmark answered 503/)
    end
  end
end
