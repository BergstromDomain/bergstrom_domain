# spec/requests/system_admin/jobs_spec.rb
require "rails_helper"

# Mission Control Jobs at /system_admin/jobs (Snags #129, #131, #135): an email that still fails after
# MailDeliveryJob's retries lands in Solid Queue's failed jobs, and System Admins see, retry or discard
# it here. Only System Admins, behind the same check as User Management (SystemAdmin::BaseController).
RSpec.describe "System Admin jobs dashboard", type: :request do
  let(:sam)        { create(:user, :system_admin) }
  let(:adam_admin) { create(:user, :admin) }
  let(:uno)        { create(:user) }
  let(:charlie)    { create(:user, :content_creator) }

  # Mission Control reads Solid Queue, which production uses; the suite's default adapter is :test.
  around do |example|
    adapter = ActiveJob::Base.queue_adapter
    ActiveJob::Base.queue_adapter = :solid_queue
    example.run
  ensure
    ActiveJob::Base.queue_adapter = adapter
  end

  # A verification email enqueued through Solid Queue and failed the way a worker fails it, after
  # MailDeliveryJob's last retry.
  def fail_a_mail_job
    active_job = MailDeliveryJob.perform_later("UserMailer", "verify_email", "deliver_now", args: [ create(:user, :pending) ])
    job = SolidQueue::Job.find_by!(active_job_id: active_job.job_id)
    job.failed_with(Postmark::TimeoutError.new(Timeout::Error.new("execution expired")))
    job
  end

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Shows Sam SysAdmin the failed jobs, with a failed email and its error" do
      fail_a_mail_job
      sign_in_as(sam)

      get "/system_admin/jobs/applications/bergstromdomain/failed/jobs"

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("MailDeliveryJob", "Postmark::TimeoutError")
    end

    it "Opens the dashboard for Sam SysAdmin at /system_admin/jobs" do
      sign_in_as(sam)
      get "/system_admin/jobs"

      expect(response).to have_http_status(:redirect).or have_http_status(:ok)
      follow_redirect! while response.redirect?
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Failed")
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    { "Adam Admin" => :adam_admin, "Uno User" => :uno, "Charlie Content Creator" => :charlie }.each do |name, persona|
      it "Refuses #{name}, like User Management" do
        sign_in_as(send(persona))
        get "/system_admin/jobs"

        expect(response).to redirect_to(root_path)
        expect(flash[:alert]).to eq("You are not authorised to access that page.")
      end
    end

    it "Sends Gary Guest to sign in" do
      get "/system_admin/jobs"

      # The literal path: after a request into the engine, new_session_path would carry its prefix.
      expect(response).to redirect_to("/session/new")
    end

    it "Refuses Adam Admin a failed job's page too, not only the dashboard's front page" do
      job = fail_a_mail_job
      sign_in_as(adam_admin)

      get "/system_admin/jobs/applications/bergstromdomain/jobs/#{job.active_job_id}"

      expect(response).to redirect_to(root_path)
    end
  end

  # 3) Alternative Paths ──────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Lets Rita Root, another System Admin, in as well" do
      sign_in_as(create(:user, :system_admin))
      get "/system_admin/jobs/applications/bergstromdomain/failed/jobs"

      expect(response).to have_http_status(:ok)
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Doesn't ask Sam for a separate HTTP password: the app's own sign-in is the gate" do
      sign_in_as(sam)
      get "/system_admin/jobs/applications/bergstromdomain/failed/jobs"

      expect(response).not_to have_http_status(:unauthorized)
      expect(response.headers["WWW-Authenticate"]).to be_nil
    end

    it "Shows an empty failed list when nothing has failed" do
      sign_in_as(sam)
      get "/system_admin/jobs/applications/bergstromdomain/failed/jobs"

      expect(response).to have_http_status(:ok)
      expect(response.body).not_to include("Postmark::TimeoutError")
    end
  end
end
