# spec/features/shared/bullet_suite_guard_spec.rb
require "rails_helper"

# The suite guard (Snag #6, spec/support/bullet_helpers.rb) also wraps non-JS feature specs: rack_test runs
# the app in the example's thread, so an N+1 in a page fails the feature spec that visits it.
RSpec.describe "Bullet suite guard in feature specs", type: :feature do
  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Runs a non-JS feature spec with Bullet raising on N+1 queries only" do
      skip "BULLET_REPORT mode records instead of guarding" if BulletReport.recording?

      visit root_path
      expect(page).to have_css("[data-testid='home']")
      expect(Bullet.enable?).to be(true)
      expect(UniformNotifier::Raise.active?).to be_present
      expect(Bullet.unused_eager_loading_enable?).to be(false)
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Fails a page visit that has an N+1 query" do
      skip "BULLET_REPORT mode records instead of guarding" if BulletReport.recording?

      create_list(:blog_post, 2)
      allow_any_instance_of(PagesController).to receive(:home) { BlogPost.all.each { |post| post.user.email_address } }

      expect { visit root_path }.to raise_error(Bullet::Notification::UnoptimizedQueryError)
    end
  end

  # 3) Alternative Paths ──────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Leaves out a group tagged bullet_guard: false", bullet_guard: false do
      skip "BULLET_REPORT mode records instead of guarding" if BulletReport.recording?

      expect(Bullet.enable?).to be(false)
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Doesn't guard JS feature specs, whose requests run in another thread" do
      expect(BulletSuiteGuard.guard?(type: :feature, js: true)).to be(false)
    end
  end
end
