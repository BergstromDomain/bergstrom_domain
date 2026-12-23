# app/services/snag_report_service.rb
#
# Reports one snag from the terminal (Snag Block 6, Q-B4): how Claude Code, or Nik, files a snag without the
# web form. It starts New and Medium like any report, with Source "Claude Code". The reporter is the first
# System Admin (Nik's account, Q-B5), so no email is typed or stored in the repo; reporter_email picks
# someone else. Anything wrong raises Error with the reason, and nothing is saved.
#
#   snag = SnagReportService.call(summary: "…", description: "…", app: "recipes", kind: "bug")
#
# Used by `bin/rails "snag:report[Summary,app,kind]" DESCRIPTION_FILE=path` (lib/tasks/snag.rake).
class SnagReportService
  class Error < StandardError; end

  def self.call(summary:, description:, app:, kind: "bug", reporter_email: nil, source: :claude_code, priority: "medium",
                todo_key: nil)
    snag = reporter(reporter_email).snags.new(summary: summary, app: app, kind: kind, source: source, priority: priority,
                                               todo_key: todo_key, description: description_html(description))
    raise Error, snag.errors.full_messages.to_sentence unless snag.save

    snag
  end

  # Nik's account (the first System Admin) unless an email names someone else.
  def self.reporter(email)
    if email.present?
      User.find_by(email_address: email.strip.downcase) || raise(Error, "No user with the email #{email}")
    else
      User.system_admin.order(:id).first || raise(Error, "No reporter: there is no System Admin; give REPORTER_EMAIL")
    end
  end

  # Plain text to the rich-text Description: one <div> per paragraph, line breaks kept, everything escaped.
  def self.description_html(text)
    text.to_s.strip.split(/\n{2,}/).map { |paragraph|
      "<div>#{ERB::Util.html_escape(paragraph.strip).gsub("\n", '<br>')}</div>"
    }.join
  end
end
