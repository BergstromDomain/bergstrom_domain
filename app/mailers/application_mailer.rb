class ApplicationMailer < ActionMailer::Base
  default from: "no-reply@bergstromdomain.com"
  layout "mailer"
end
