# app/jobs/mail_delivery_job.rb
# The job every deliver_later runs (config.action_mailer.delivery_job in config/application.rb).
# A temporary Postmark or network error is retried with a growing wait (about 3 s, 18 s, 83 s,
# 4 min), then the job fails into Solid Queue's failed jobs. A permanent error (a refused address,
# a wrong API token) isn't listed, so it fails at once: trying again can't fix it (Snag #134).
class MailDeliveryJob < ActionMailer::MailDeliveryJob
  TEMPORARY_ERRORS = [
    Postmark::TimeoutError,               # Postmark wraps Timeout::Error (open and read timeouts)
    Postmark::HttpClientError,            # a broken HTTP response
    Postmark::InternalServerError,        # Postmark's own 500
    Postmark::UnexpectedHttpResponseError, # another 5xx
    Errno::ECONNREFUSED,
    Errno::ECONNRESET,
    Errno::EHOSTUNREACH,
    Errno::ETIMEDOUT,
    SocketError,                          # DNS
    OpenSSL::SSL::SSLError
  ].freeze

  retry_on(*TEMPORARY_ERRORS, wait: :polynomially_longer, attempts: 5)
end
