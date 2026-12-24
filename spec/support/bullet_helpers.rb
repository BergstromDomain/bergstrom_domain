# spec/support/bullet_helpers.rb

# Three ways to use Bullet in specs. Bullet is off in the test env otherwise.
#
# 0. Suite guard (Snag #6): every request spec and non-JS feature spec runs
#    with Bullet raising on N+1 queries (USE) only, so a new N+1 in a page
#    fails the spec that loads it. Unused eager loading (AVOID) and counter
#    caches aren't raised here: most AVOIDs in the suite are redirects and
#    empty pages. Bullet only sees an N+1 across two or more records, so a
#    page loaded with one record passes however it queries: guard examples in
#    spec/requests/eager_loading_spec.rb seed two. Tag a group
#    `bullet_guard: false` to leave it out (`bullet_report: false` only leaves
#    it out of the report). In BULLET_REPORT mode the report replaces the guard.
#
# 1. Guard: `without_n_plus_one_queries { ... }` turns Bullet on (raising) for
#    just the block, so a spec can assert code has no N+1 queries. A request
#    made inside the block is checked by Bullet's own Rack middleware; plain
#    code is checked when the block ends. Either way a flagged query raises
#    Bullet::Notification::UnoptimizedQueryError.
#
# 2. Report (opt-in): `BULLET_REPORT=tmp/bullet.jsonl bundle exec rspec ...`
#    runs every request spec and non-JS feature spec with Bullet on but NOT
#    raising, and appends each warning to that file as one JSON line: the
#    example's file:line, USE / AVOID / COUNTER_CACHE, the model, the
#    associations, the request and the call stack. Used by the
#    n-plus-one-hunter subagent. JS feature specs are skipped: their requests
#    run in Puma's thread, outside the example. Tag an example group
#    `bullet_report: false` to leave it out. Without the variable nothing
#    changes.

# The one reviewed false positive. config/environments/development.rb repeats it
# (config can't load spec/support), so change both together.
BULLET_SAFELIST = [
  { type: :unused_eager_loading, class_name: "ActiveStorage::Attachment", association: :blob }
].freeze

module BulletReport
  KINDS = {
    "Bullet::Notification::NPlusOneQuery" => "USE",
    "Bullet::Notification::UnusedEagerLoading" => "AVOID",
    "Bullet::Notification::CounterCache" => "COUNTER_CACHE"
  }.freeze

  class << self
    attr_accessor :current_url, :recorded_examples

    def path = @path
    def recording? = !@path.nil?

    # Which examples report mode records: request specs and non-JS feature
    # specs (rack_test runs the app in the example's thread), unless the
    # group is tagged `bullet_report: false`.
    def record?(metadata)
      return false if metadata[:bullet_report] == false

      metadata[:type] == :request || (metadata[:type] == :feature && !metadata[:js])
    end

    # A report file must live under the app's tmp/ (the hunter never writes
    # anywhere else).
    def resolve(value)
      tmp = Rails.root.join("tmp").expand_path
      resolved = Pathname.new(File.expand_path(value.to_s, Rails.root))
      unless resolved.to_s.start_with?("#{tmp}/")
        raise ArgumentError, "BULLET_REPORT must be a file under #{tmp}/, got #{value.inspect}"
      end

      resolved
    end

    # Bullet on, not raising, every warning appended to `file`, for the block.
    # Restores Bullet's previous on/off state afterwards.
    def recording_to(file)
      saved = BulletHelpers.settings
      @path = Pathname.new(file)
      Bullet.enable = true
      Bullet.raise  = false
      Bullet.n_plus_one_query_enable     = true
      Bullet.unused_eager_loading_enable = true
      Bullet.counter_cache_enable        = true
      BulletHelpers.apply_safelist
      yield
    ensure
      @path = nil
      BulletHelpers.restore(saved)
    end

    # Before the suite: an empty report, and no examples counted yet.
    def start!(report)
      FileUtils.mkdir_p(report.dirname)
      File.write(report, "")
      self.recorded_examples = 0
    end

    # After the suite: the summary lines to print.
    def finish!(report)
      count = File.foreach(report).count
      recorded = recorded_examples.to_i
      lines = [ "Bullet report: #{count} warning(s) from #{recorded} recorded example(s) " \
                "written to #{report.relative_path_from(Rails.root)}" ]
      lines << "Bullet report: no example was recorded (only request and non-JS feature specs are)" if recorded.zero?
      lines
    end

    # Called just before Bullet.end_request throws the request's warnings away
    # (Bullet's Rack middleware calls end_request in its own ensure, so nothing
    # outside the middleware can read them afterwards).
    def capture!
      return unless recording? && Bullet.start? && Bullet.notification_collector

      Bullet.notification? # runs the unused-eager-loading check, as the middleware does
      lines = Bullet.notification_collector.collection.map { |notification| entry(notification).to_json }
      File.open(@path, "a") { |f| lines.each { |line| f.puts(line) } } if lines.any?
    end

    private

    def entry(notification)
      example = RSpec.current_example
      {
        example: example&.location,
        description: example&.full_description,
        kind: KINDS.fetch(notification.class.name, notification.class.name),
        model: notification.base_class.to_s,
        associations: notification.associations.map(&:to_s),
        url: current_url,
        body: notification.body,
        call_stack: Array(notification.instance_variable_get(:@callers))
      }
    end
  end

  # Prepended to Bullet's singleton: capture before the warnings are cleared.
  module EndRequestHook
    # A failed report write still raises, but never leaves Bullet's request
    # state behind for the next example.
    def end_request
      BulletReport.capture!
    ensure
      BulletReport.current_url = nil
      super
    end
  end

  # Prepended to Bullet::Rack: remember which request the warnings belong to.
  module RackHook
    def call(env)
      if BulletReport.recording?
        query = env["QUERY_STRING"].presence
        BulletReport.current_url = "#{env['REQUEST_METHOD']} #{env['PATH_INFO']}#{"?#{query}" if query}"
      end
      super
    end
  end
end

module BulletSuiteGuard
  # The same examples as report mode: request specs and non-JS feature specs.
  def self.guard?(metadata)
    return false if metadata[:bullet_guard] == false

    metadata[:type] == :request || (metadata[:type] == :feature && !metadata[:js])
  end

  # Bullet on and raising on N+1 queries only, for the block; every setting is put back afterwards.
  def self.guarding
    saved = BulletHelpers.settings
    Bullet.enable = true
    Bullet.raise  = true
    Bullet.n_plus_one_query_enable     = true
    Bullet.unused_eager_loading_enable = false
    Bullet.counter_cache_enable        = false
    BulletHelpers.apply_safelist
    yield
  ensure
    BulletHelpers.restore(saved)
  end
end

Bullet.singleton_class.prepend(BulletReport::EndRequestHook)
Bullet::Rack.prepend(BulletReport::RackHook)

module BulletHelpers
  def self.apply_safelist
    BULLET_SAFELIST.each do |entry|
      listed = Bullet.get_safelist_associations(entry[:type], entry[:class_name])
      Bullet.add_safelist(entry) unless listed.include?(entry[:association])
    end
  end

  # Bullet's per-check switches as set, not Bullet's readers: those answer false for every check
  # while Bullet is off, and writing that back would leave the checks off for the next
  # `Bullet.enable = true`. nil means "on" to Bullet.
  CHECK_SWITCHES = %i[@n_plus_one_query_enable @unused_eager_loading_enable @counter_cache_enable].freeze

  # Bullet's on/off, raising and per-check switches, to put back after a block.
  def self.settings
    { enable: Bullet.enable?, raise: UniformNotifier::Raise.active?.present?,
      checks: CHECK_SWITCHES.to_h { |name| [ name, Bullet.instance_variable_get(name) ] } }
  end

  def self.restore(saved)
    Bullet.enable = saved[:enable]
    Bullet.raise  = saved[:raise]
    saved[:checks].each { |name, value| Bullet.instance_variable_set(name, value) }
  end

  # Every check, raising, for the block (inside the suite guard too, which raises on N+1 only).
  def without_n_plus_one_queries
    saved = BulletHelpers.settings
    Bullet.enable = true
    Bullet.raise  = true
    Bullet.n_plus_one_query_enable     = true
    Bullet.unused_eager_loading_enable = true
    Bullet.counter_cache_enable        = true
    BulletHelpers.apply_safelist
    Bullet.start_request
    yield
    Bullet.perform_out_of_channel_notifications if Bullet.notification?
  ensure
    begin
      Bullet.end_request
    ensure
      BulletHelpers.restore(saved)
    end
  end
end

RSpec.configure do |config|
  config.include BulletHelpers, type: :request

  if ENV["BULLET_REPORT"].present?
    report = BulletReport.resolve(ENV["BULLET_REPORT"])

    config.before(:suite) { BulletReport.start!(report) }

    config.around(:each) do |example|
      if BulletReport.record?(example.metadata)
        BulletReport.recorded_examples = BulletReport.recorded_examples.to_i + 1
        BulletReport.recording_to(report) { example.run }
      else
        example.run
      end
    end

    config.after(:suite) { puts "", *BulletReport.finish!(report) }
  else
    config.around(:each) do |example|
      BulletSuiteGuard.guard?(example.metadata) ? BulletSuiteGuard.guarding { example.run } : example.run
    end
  end
end
