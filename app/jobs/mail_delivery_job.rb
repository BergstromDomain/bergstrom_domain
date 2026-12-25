# app/jobs/mail_delivery_job.rb
# The job every deliver_later runs (config.action_mailer.delivery_job in config/application.rb).
# A temporary Postmark or network error is retried with a growing wait (about 3 s, 18 s, 83 s,
# 4 min), then the job fails into Solid Queue's failed jobs, where System Admins see it under
# System Admin › Background Jobs. A permanent error (a refused address, a wrong API token, a 4xx)
# isn't retried: it fails at once, since trying again can't fix it (Snag #134).
class MailDeliveryJob < ActionMailer::MailDeliveryJob
  # Postmark raises UnexpectedHttpResponseError for every status it has no class of its own for,
  # 4xx included; only a 429 (too many requests) or a 5xx becomes this, and is retried.
  class TemporaryResponseError < StandardError; end

  TEMPORARY_ERRORS = [
    Postmark::TimeoutError,        # Postmark wraps Timeout::Error (open and read timeouts)
    Postmark::HttpClientError,     # a broken HTTP response
    Postmark::InternalServerError, # Postmark's own 500
    TemporaryResponseError,        # a 429 or another 5xx (see around_perform)
    Errno::ECONNREFUSED,
    Errno::ECONNRESET,
    Errno::EHOSTUNREACH,
    Errno::ENETUNREACH,
    Errno::ETIMEDOUT,
    Errno::EPIPE,
    EOFError,                      # the connection closed mid-request
    SocketError,                   # DNS
    OpenSSL::SSL::SSLError
  ].freeze

  retry_on(*TEMPORARY_ERRORS, wait: :polynomially_longer, attempts: 5)

  around_perform do |_job, block|
    block.call
  rescue Postmark::UnexpectedHttpResponseError => error
    status = error.status_code.to_i
    raise unless status == 429 || status >= 500

    raise TemporaryResponseError, "Postmark answered #{status}: #{error.message}"
  end
end
