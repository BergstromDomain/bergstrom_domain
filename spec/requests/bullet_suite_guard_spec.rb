# spec/requests/bullet_suite_guard_spec.rb
require "rails_helper"

# Every request spec and non-JS feature spec runs with Bullet raising on N+1 queries (USE) only
# (Snag #6): a new N+1 in a page fails the spec that loads it. Unused eager loading (AVOID) is left
# to without_n_plus_one_queries guards and the BULLET_REPORT survey, because most AVOIDs in the suite
# are redirects and empty pages (docs/test-results/n-plus-one-survey-2026-12.md). These examples drive
# BulletSuiteGuard.guarding directly, so the group opts out of the suite-wide guard.
RSpec.describe "Bullet suite guard", type: :request, bullet_report: false do
  def seed_on_home(&block)
    allow_any_instance_of(PagesController).to receive(:home, &block)
  end

  def bullet_settings
    [ Bullet.enable?, UniformNotifier::Raise.active?.present?, Bullet.n_plus_one_query_enable?,
      Bullet.unused_eager_loading_enable?, Bullet.counter_cache_enable? ]
  end

  before { create_list(:blog_post, 2) }

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Fails a request that has an N+1 query" do
      seed_on_home { BlogPost.all.each { |post| post.user.email_address } }

      expect { BulletSuiteGuard.guarding { get root_path } }
        .to raise_error(Bullet::Notification::UnoptimizedQueryError, /USE eager loading/)
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Doesn't fail a request for an unused eager load" do
      seed_on_home { BlogPost.includes(:user).to_a }

      BulletSuiteGuard.guarding { get root_path }

      expect(response).to have_http_status(:ok)
    end

    it "Doesn't fail a request for a missing counter cache" do
      seed_on_home { BlogPost.includes(:user).each { |post| post.user.blog_posts.size } }

      BulletSuiteGuard.guarding { get root_path }

      expect(response).to have_http_status(:ok)
    end
  end

  # 3) Alternative Paths ──────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Still fails an unused eager load inside without_n_plus_one_queries, then goes back to N+1 only" do
      BulletSuiteGuard.guarding do
        expect { without_n_plus_one_queries { BlogPost.includes(:user).to_a } }
          .to raise_error(Bullet::Notification::UnoptimizedQueryError, /AVOID eager loading/)
        expect(Bullet.unused_eager_loading_enable?).to be(false)
        expect(UniformNotifier::Raise.active?).to be_present
      end
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Puts every Bullet setting back afterwards, even when the block raises" do
      before = bullet_settings

      expect { BulletSuiteGuard.guarding { raise "boom" } }.to raise_error("boom")

      expect(bullet_settings).to eq(before)
    end

    it "Guards request specs and non-JS feature specs, not JS ones or groups tagged bullet_report: false" do
      expect(BulletSuiteGuard.guard?(type: :request)).to be(true)
      expect(BulletSuiteGuard.guard?(type: :feature)).to be(true)
      expect(BulletSuiteGuard.guard?(type: :feature, js: true)).to be(false)
      expect(BulletSuiteGuard.guard?(type: :request, bullet_report: false)).to be(false)
      expect(BulletSuiteGuard.guard?(type: :model)).to be(false)
    end
  end
end
