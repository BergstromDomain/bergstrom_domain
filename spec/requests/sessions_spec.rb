# spec/requests/sessions_spec.rb
require "rails_helper"

# Sign-in respects User#status: only active users get a session (Sign-up Block 1).
RSpec.describe "Sessions", type: :request do
  let(:pat) { create(:user, first_name: "Pat", last_name: "Pending",   status: "pending") }
  let(:sue) { create(:user, first_name: "Sue", last_name: "Suspended", status: "suspended") }
  let(:uno) { create(:user, first_name: "Uno", last_name: "User") }

  # Pat hasn't verified her email, so she is told to verify first (Block 3); a pending user whose
  # email is verified gets the waiting message.
  let(:pending_message)   { "Please verify your email address first. Use Resend verification email below if you need a new link." }
  let(:waiting_message)   { "Your sign up request is waiting for a system admin's approval." }
  let(:suspended_message) { "Your account is suspended." }
  let(:wrong_message)     { "Try another email address or password." }

  def sign_in_with(user, password: "password123", email: user.email_address)
    post session_path, params: { email_address: email, password: password }
  end

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Gives Uno a session and a session cookie" do
      expect { sign_in_with(uno) }.to change(uno.sessions, :count).by(1)
      expect(response).to redirect_to(root_url)
      expect(cookies[:session_id]).to be_present
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    # Snag #119: the session has no show, edit or update action, so they aren't routed (a request
    # for one already gave a 404, which is why this checks the routes, not a response).
    { "GET /session" => [ "/session", :get ], "GET /session/edit" => [ "/session/edit", :get ],
      "PATCH /session" => [ "/session", :patch ], "PUT /session" => [ "/session", :put ] }.each do |name, (path, verb)|
      it "Doesn't route #{name}, which has no action" do
        expect { Rails.application.routes.recognize_path(path, method: verb) }.to raise_error(ActionController::RoutingError)
      end
    end

    it "Sends Gary to sign in when he signs out without a session" do
      delete session_path
      expect(response).to redirect_to(new_session_path)
    end

    it "Refuses Pat with the pending message, creating no session and no cookie" do
      pat
      expect { sign_in_with(pat) }.not_to change(Session, :count)
      expect(response).to redirect_to(new_session_path)
      expect(flash[:alert]).to eq(pending_message)
      expect(cookies[:session_id]).to be_blank
    end

    it "Refuses Sue with the suspended message, creating no session and no cookie" do
      sue
      expect { sign_in_with(sue) }.not_to change(Session, :count)
      expect(response).to redirect_to(new_session_path)
      expect(flash[:alert]).to eq(suspended_message)
      expect(cookies[:session_id]).to be_blank
    end

    it "Gives Pat the ordinary message for a wrong password, not her status" do
      pat
      expect { sign_in_with(pat, password: "wrong-password") }.not_to change(Session, :count)
      expect(response).to redirect_to(new_session_path)
      expect(flash[:alert]).to eq(wrong_message)
    end

    it "Gives Sue the ordinary message for a wrong password, not her status" do
      sue
      expect { sign_in_with(sue, password: "wrong-password") }.not_to change(Session, :count)
      expect(response).to redirect_to(new_session_path)
      expect(flash[:alert]).to eq(wrong_message)
    end
  end

  # 3) Alternative Paths ───────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Still routes signing in and out" do
      expect(Rails.application.routes.recognize_path("/session/new", method: :get)).to include(controller: "sessions", action: "new")
      expect(Rails.application.routes.recognize_path("/session", method: :post)).to include(controller: "sessions", action: "create")
      expect(Rails.application.routes.recognize_path("/session", method: :delete)).to include(controller: "sessions", action: "destroy")
    end

    it "Lets Pat sign in once she has been approved" do
      pat.update!(status: "active")
      expect { sign_in_with(pat) }.to change(pat.sessions, :count).by(1)
      expect(response).to redirect_to(root_url)
    end

    it "Lets Sue sign in again once she has been reactivated" do
      sue.update!(status: "active")
      expect { sign_in_with(sue) }.to change(sue.sessions, :count).by(1)
      expect(response).to redirect_to(root_url)
    end

    it "Lets Pat reset her password but still refuses her sign-in with the pending message" do
      patch password_path(pat.password_reset_token),
            params: { password: "new-password1", password_confirmation: "new-password1" }
      expect(response).to redirect_to(new_session_path)
      expect(flash[:notice]).to eq("Password has been reset.")

      expect { sign_in_with(pat, password: "new-password1") }.not_to change(Session, :count)
      expect(flash[:alert]).to eq(pending_message)
    end

    it "Keeps the waiting-for-approval message for Pat once her email is verified" do
      pat.update!(email_verified_at: Time.current)
      expect { sign_in_with(pat) }.not_to change(Session, :count)
      expect(flash[:alert]).to eq(waiting_message)
    end

    it "Doesn't send Pat on to the page she asked for before signing in" do
      get settings_path
      expect(response).to redirect_to(new_session_path)

      sign_in_with(pat)
      expect(response).to redirect_to(new_session_path)
      expect(flash[:alert]).to eq(pending_message)
    end

    # White-box: every app Start Page choice an active user can sign in to (Authentication#*_start_page_url).
    {
      %w[blog_posts browse_posts]         => ->(_user) { blog_posts_url },
      %w[blog_posts filter_posts]         => ->(_user) { filter_blog_posts_url },
      %w[blog_posts my_published_posts]   => ->(user) { filter_blog_posts_url(author_id: user.id, published: "published") },
      %w[blog_posts my_unpublished_posts] => ->(user) { filter_blog_posts_url(author_id: user.id, published: "draft") },
      %w[recipes food_types]              => ->(_user) { food_types_url },
      %w[recipes languages]               => ->(_user) { languages_url },
      %w[event_tracker events_by_day]     => ->(_user) { events_by_day_url },
      %w[event_tracker events_by_week]    => ->(_user) { events_by_week_url },
      %w[event_tracker events_by_month]   => ->(_user) { events_by_month_url },
      %w[event_tracker event_types]       => ->(_user) { event_types_url }
    }.each do |(app, start_page), expected_url|
      it "Sends Uno to the #{app} '#{start_page}' Start Page after signing in" do
        uno.update!(start_page: app)
        uno.app_settings_for(app).update!(start_page: start_page)
        sign_in_with(uno)
        expect(response).to redirect_to(instance_exec(uno, &expected_url))
      end
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    # Snag #122: the ways the Start Page table falls through: Home wins over saved app pages, and an
    # app with no page chosen in it opens on its landing page.
    it "Sends Uno to the home page when his Start Page is Home, even with a Chronicle page saved" do
      uno.app_settings_for("blog_posts").update!(start_page: "filter_posts")
      expect(uno.start_page).to eq("home")
      sign_in_with(uno)
      expect(response).to redirect_to(root_url)
    end

    { "blog_posts" => -> { chronicle_url }, "recipes" => -> { cookbook_url },
      "event_tracker" => -> { event_tracker_url } }.each do |app, landing_url|
      it "Sends Uno to the #{app} landing page when it is his Start Page but no page in it is chosen" do
        uno.update!(start_page: app)
        sign_in_with(uno)
        expect(response).to redirect_to(instance_exec(&landing_url))
      end
    end

    # Snag #126. The test cache counts nothing, so the store reports the attempt number directly
    # (as in spec/requests/registrations_spec.rb).
    it "Refuses an 11th sign-in within 3 minutes with \"Try again later.\", creating no session" do
      allow(SessionsController.cache_store).to receive(:increment).and_return(11)
      expect { sign_in_with(uno) }.not_to change(Session, :count)
      expect(response).to redirect_to(new_session_path)
      expect(flash[:alert]).to eq("Try again later.")
    end

    it "Still lets the 10th sign-in within 3 minutes through" do
      allow(SessionsController.cache_store).to receive(:increment).and_return(10)
      expect { sign_in_with(uno) }.to change(uno.sessions, :count).by(1)
      expect(response).to redirect_to(root_url)
    end

    it "Refuses a suspended System Admin too: status beats role" do
      # Sam SysAdmin after being suspended: the role doesn't get round the status check.
      suspended_sam = create(:user, :system_admin, first_name: "Sam", last_name: "SysAdmin", status: "suspended")
      expect { sign_in_with(suspended_sam) }.not_to change(Session, :count)
      expect(flash[:alert]).to eq(suspended_message)
      expect(response).to redirect_to(new_session_path)
      expect(cookies[:session_id]).to be_blank
    end

    it "Refuses Sue with the suspended message when her email is typed in capitals" do
      sign_in_with(sue, email: sue.email_address.upcase)
      expect(flash[:alert]).to eq(suspended_message)
      expect(response).to redirect_to(new_session_path)
      expect(sue.sessions.count).to eq(0)
    end
  end
end
