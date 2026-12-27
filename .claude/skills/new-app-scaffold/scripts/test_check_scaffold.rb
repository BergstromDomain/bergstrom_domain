# .claude/skills/new-app-scaffold/scripts/test_check_scaffold.rb
#
# Offline test for check_scaffold.rb's AppCatalog checks (Snag #168): an entry runs to the next
# App.new( or the line closing the list, so a brand or tag line holding a parenthesis doesn't cut it
# short (Snag #78). Runs the checker with --root on a scratch folder holding only app_catalog.rb, and
# reads the three AppCatalog lines; every other check reports MISS there, which is expected.
#
#   ruby .claude/skills/new-app-scaffold/scripts/test_check_scaffold.rb
require "open3"
require "tmpdir"
require "fileutils"

CHECKER = File.expand_path("check_scaffold.rb", __dir__)

def catalog(logbook_entry)
  <<~RUBY
    module AppCatalog
      APPS = [
        App.new(key: :blog_posts, brand: "Chronicle", path_helper: :chronicle_path, category: :personal,
                tagline: "Write it down."),
    #{logbook_entry}
        App.new(key: :snag, brand: "Snag", path_helper: :snag_path, category: :personal,
                tagline: "Report what's broken.")
      ].freeze

      UPCOMING = [
      ].freeze
    end
  RUBY
end

WITH_PARENS = <<~RUBY.chomp
        App.new(key: :logbook, brand: "Logbook", path_helper: :logbook_path, category: :personal,
                tagline: "Log it (all of it), and see (roughly) how far you've come."),
RUBY
NO_TAGLINE = <<~RUBY.chomp
        App.new(key: :logbook, brand: "Logbook", path_helper: :logbook_path, category: :personal),
RUBY

def run(entry)
  Dir.mktmpdir("check-scaffold-test") do |root|
    FileUtils.mkdir_p(File.join(root, "app/models"))
    File.write(File.join(root, "app/models/app_catalog.rb"), catalog(entry))
    out, _status = Open3.capture2e("ruby", CHECKER, "--prefix", "Logbook", "--root", root)
    out.lines.select { _1.include?("AppCatalog") }
  end
end

def status_of(lines, label) = lines.find { _1.include?(label) }.to_s[/\A\s*(ok|MISS)/, 1]

failures = 0
check = lambda do |name, ok|
  failures += 1 unless ok
  puts "#{ok ? 'PASS' : 'FAIL'}: #{name}"
end

lines = run(WITH_PARENS)
check.("1) Happy Path: an entry with parentheses in its tag line has its brand and path", status_of(lines, "AppCatalog entry :logbook") == "ok")
check.("1) Happy Path: ...its category", status_of(lines, "has a category") == "ok")
check.("1) Happy Path: ...and its tag line (the entry isn't cut at the first ')')", status_of(lines, "has a tag line") == "ok")
check.("1) Happy Path: ...and isn't Coming Soon", status_of(lines, "no longer in UPCOMING") == "ok")

lines = run(NO_TAGLINE)
# Snag's entry follows Logbook's: had the entry run on into it, Snag's tag line would count here.
check.("2) Negative Path: an entry without a tag line misses the tag-line check (the next app's isn't borrowed)", status_of(lines, "has a tag line") == "MISS")
check.("2) Negative Path: ...and still has its brand and category", status_of(lines, "AppCatalog entry :logbook") == "ok" && status_of(lines, "has a category") == "ok")

total = 6
puts "#{total - failures}/#{total} passed"
exit(failures.zero? ? 0 : 1)
