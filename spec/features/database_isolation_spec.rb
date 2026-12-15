# spec/features/database_isolation_spec.rb
require "rails_helper"

# Guards the non-js example transaction set up in spec/rails_helper.rb. In
# Rails 8.1, the end of every request hands the thread's connection back to
# the pool when its transaction is not joinable. A non-js feature example runs
# its requests in the test thread, so without a pinned connection its next
# query could land on another pooled connection that cannot see the example's
# uncommitted rows: RecordNotFound, a foreign-key error, or a signed-in user
# sent back to the Sign In page, about 1 full run in 3.
RSpec.describe "Database isolation between examples", type: :feature do
  # What a Puma thread left over from an earlier js example can do: take
  # connections from the pool and give them back while this example is idle.
  def use_the_pool_from_another_thread
    pool = ActiveRecord::Base.connection_pool
    Thread.new do
      first  = pool.checkout
      second = pool.checkout
      pool.checkin(first)
      pool.checkin(second)
    end.join
  end

  let!(:user) { create(:user, email_address: "isolation@example.com") }

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Keeps the example's records visible after a request" do
      visit new_session_path
      expect(User.exists?(user.id)).to be(true)
    end

    it "Keeps the user signed in across requests" do
      sign_in_as(user)
      visit settings_path
      expect(page).to have_current_path(settings_path)
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Does not lose the example's records when another thread uses the pool between requests" do
      visit new_session_path
      use_the_pool_from_another_thread
      expect(User.exists?(user.id)).to be(true)
    end

    it "Does not sign the user out when another thread uses the pool between requests" do
      sign_in_as(user)
      use_the_pool_from_another_thread
      visit settings_path
      expect(page).to have_current_path(settings_path)
    end
  end

  # 3) Alternative Paths ──────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Lets a record created after a request refer to one created before it" do
      visit new_session_path
      use_the_pool_from_another_thread
      expect { create(:event, user: user) }.to change(Event, :count).by(1)
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Starts with only this example's user (nothing left by the example before)" do
      expect(User.pluck(:email_address)).to eq([ "isolation@example.com" ])
    end

    it "Still starts with only this example's user in the next example" do
      expect(User.pluck(:email_address)).to eq([ "isolation@example.com" ])
    end
  end
end
