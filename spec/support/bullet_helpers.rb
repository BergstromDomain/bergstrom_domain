# spec/support/bullet_helpers.rb

# Two ways to use Bullet in specs. Bullet is off in the test env otherwise.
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
      was_enabled = Bullet.enable?
      was_raising = UniformNotifier::Raise.active?.present?
      @path = Pathname.new(file)
      Bullet.enable = true
      Bullet.raise  = false
      BulletHelpers.apply_safelist
      yield
    ensure
      @path = nil
      Bullet.raise  = was_raising
      Bullet.enable = was_enabled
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

Bullet.singleton_class.prepend(BulletReport::EndRequestHook)
Bullet::Rack.prepend(BulletReport::RackHook)

module BulletHelpers
  def self.apply_safelist
    BULLET_SAFELIST.each do |entry|
      listed = Bullet.get_safelist_associations(entry[:type], entry[:class_name])
      Bullet.add_safelist(entry) unless listed.include?(entry[:association])
    end
  end

  def without_n_plus_one_queries
    was_enabled = Bullet.enable?
    Bullet.enable = true
    Bullet.raise  = true
    BulletHelpers.apply_safelist
    Bullet.start_request
    yield
    Bullet.perform_out_of_channel_notifications if Bullet.notification?
  ensure
    begin
      Bullet.end_request
    ensure
      Bullet.raise  = false
      Bullet.enable = was_enabled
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
  end
end
