# spec/requests/system_admin/jobs_spec.rb
require "rails_helper"

# Mission Control Jobs at /system_admin/jobs (Snags #129, #131, #135): an email that still fails after
# MailDeliveryJob's retries lands in Solid Queue's failed jobs, and System Admins see, retry or discard
# it here. Only System Admins, behind the same check as User Management (SystemAdmin::BaseController).
#
# Paths are written out: after a request into the engine, the spec's own route helpers (root_path,
# new_session_path) would carry the engine's prefix and hide where a redirect really goes.
RSpec.describe "System Admin jobs dashboard", type: :request do
  let(:sam)        { create(:user, :system_admin) }
  let(:adam_admin) { create(:user, :admin) }
  let(:uno)        { create(:user) }
  let(:charlie)    { create(:user, :content_creator) }
  let(:app_path)   { "/system_admin/jobs/applications/bergstromdomain" }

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

  def failed?(job) = SolidQueue::FailedExecution.exists?(job_id: job.id)

  # Mission Control only knows a queue that holds a job, so the pause cases put an email in it first.
  def queue_an_email
    MailDeliveryJob.perform_later("UserMailer", "verify_email", "deliver_now", args: [ create(:user, :pending) ])
  end

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Shows Sam SysAdmin the failed jobs, with a failed email and its error" do
      fail_a_mail_job
      sign_in_as(sam)

      get "#{app_path}/failed/jobs"

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("MailDeliveryJob", "Postmark::TimeoutError")
    end

    it "Lets Sam SysAdmin retry a failed email: it leaves the failed list and is ready to send again" do
      job = fail_a_mail_job
      sign_in_as(sam)

      post "#{app_path}/jobs/#{job.active_job_id}/retry"

      expect(failed?(job)).to be(false)
      expect(SolidQueue::ReadyExecution.exists?(job_id: job.id)).to be(true)
    end

    it "Lets Sam SysAdmin discard a failed email: it's gone" do
      job = fail_a_mail_job
      sign_in_as(sam)

      post "#{app_path}/jobs/#{job.active_job_id}/discard"

      expect(SolidQueue::Job.exists?(job.id)).to be(false)
    end

    it "Opens the dashboard for Sam SysAdmin at /system_admin/jobs, on its queues page" do
      sign_in_as(sam)
      get "/system_admin/jobs"

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Queues", "Failed")
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    { "Adam Admin" => :adam_admin, "Uno User" => :uno, "Charlie Content Creator" => :charlie }.each do |name, persona|
      it "Refuses #{name} and sends them to the site's home page, like User Management" do
        sign_in_as(send(persona))
        get "/system_admin/jobs"

        expect(response).to redirect_to("/")
        expect(flash[:alert]).to eq("You are not authorised to access that page.")
      end
    end

    { "Adam Admin" => :adam_admin, "Uno User" => :uno }.each do |name, persona|
      it "Refuses #{name} retrying or discarding a failed email, which stays failed" do
        job = fail_a_mail_job
        sign_in_as(send(persona))

        post "#{app_path}/jobs/#{job.active_job_id}/retry"
        expect(response).to redirect_to("/")
        post "#{app_path}/jobs/#{job.active_job_id}/discard"
        expect(response).to redirect_to("/")

        expect(failed?(job)).to be(true)
      end
    end

    it "Refuses Adam Admin pausing the queue, which would stop every email" do
      queue_an_email
      sign_in_as(adam_admin)

      post "#{app_path}/queues/default/pause"

      expect(response).to redirect_to("/")
      expect(SolidQueue::Pause.exists?(queue_name: "default")).to be(false)
    end

    it "Sends Gary Guest to sign in, for a page and for a retry" do
      job = fail_a_mail_job

      get "/system_admin/jobs"
      expect(response).to redirect_to("/session/new")
      post "#{app_path}/jobs/#{job.active_job_id}/retry"
      expect(response).to redirect_to("/session/new")

      expect(failed?(job)).to be(true)
    end

    it "Refuses Adam Admin a failed job's page too, not only the dashboard's front page" do
      job = fail_a_mail_job
      sign_in_as(adam_admin)

      get "#{app_path}/jobs/#{job.active_job_id}"

      expect(response).to redirect_to("/")
    end
  end

  # 3) Alternative Paths ──────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Lets Rita Root, another System Admin, in as well" do
      sign_in_as(create(:user, :system_admin))
      get "#{app_path}/failed/jobs"

      expect(response).to have_http_status(:ok)
    end

    it "Lets Sam SysAdmin pause and resume the queue" do
      queue_an_email
      sign_in_as(sam)

      post "#{app_path}/queues/default/pause"
      expect(SolidQueue::Pause.exists?(queue_name: "default")).to be(true)
      delete "#{app_path}/queues/default/pause"
      expect(SolidQueue::Pause.exists?(queue_name: "default")).to be(false)
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Doesn't ask Sam for a separate HTTP password: the app's own sign-in is the gate" do
      sign_in_as(sam)
      get "#{app_path}/failed/jobs"

      expect(response).not_to have_http_status(:unauthorized)
      expect(response.headers["WWW-Authenticate"]).to be_nil
    end

    it "Shows an empty failed list when nothing has failed" do
      sign_in_as(sam)
      get "#{app_path}/failed/jobs"

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("There are no failed jobs")
    end

    { "Pat Pending" => :pending, "Sue Suspended" => :suspended }.each do |name, trait|
      it "Treats #{name} like Gary: no way in" do
        sign_in_as(create(:user, trait))
        get "/system_admin/jobs"

        expect(response).to have_http_status(:redirect)
        expect(response.location).not_to include("/system_admin/jobs")
      end
    end
  end
end
