#!/usr/bin/env ruby
# .claude/skills/test-case-design/scripts/coverage_gaps.rb
#
# Lists line coverage and uncovered lines for the Ruby files a change
# touched, from SimpleCov's coverage/.resultset.json. Run the full suite with
# COVERAGE=1 first.
#
#   ruby .claude/skills/test-case-design/scripts/coverage_gaps.rb               # files changed vs main
#   ruby .claude/skills/test-case-design/scripts/coverage_gaps.rb app/models/x.rb lib/y.rb
#   ruby .claude/skills/test-case-design/scripts/coverage_gaps.rb --base origin/main --min 95
#   ruby .claude/skills/test-case-design/scripts/coverage_gaps.rb --all        # every tracked file
#
# Exits 1 when any listed file is under --min (default 95), 2 when there's
# no coverage data.

require "json"
require "optparse"

options = { base: "main", min: 95.0, all: false, resultset: "coverage/.resultset.json" }
OptionParser.new do |opts|
  opts.banner = "Usage: coverage_gaps.rb [options] [files…]"
  opts.on("--base REF", "Compare against this git ref (default main)") { |v| options[:base] = v }
  opts.on("--min PERCENT", Float, "Threshold per file (default 95)") { |v| options[:min] = v }
  opts.on("--all", "Every file SimpleCov tracked") { options[:all] = true }
  opts.on("--resultset PATH", "Default coverage/.resultset.json") { |v| options[:resultset] = v }
end.parse!

unless File.exist?(options[:resultset])
  warn "No #{options[:resultset]}: run COVERAGE=1 bundle exec rspec first."
  exit 2
end

# Merge every command's results (RSpec, parallel runs …): a line counts as
# covered if any run covered it. Lines are nil when they aren't code.
coverage = {}
resultset = JSON.parse(File.read(options[:resultset]))
newest_run = resultset.values.map { |run| run["timestamp"].to_i }.max
resultset.each_value do |run|
  run.fetch("coverage", {}).each do |path, data|
    lines = data.is_a?(Hash) ? data["lines"] : data
    merged = (coverage[path] ||= Array.new(lines.size))
    lines.each_with_index do |hits, index|
      next if hits.nil?

      merged[index] = (merged[index] || 0) + hits
    end
  end
end

root = Dir.pwd
relative = ->(path) { path.delete_prefix("#{root}/") }

files =
  if options[:all]
    coverage.keys.map(&relative)
  elsif ARGV.any?
    ARGV
  else
    changed = `git diff --name-only #{options[:base]}...HEAD 2>/dev/null`.split +
              `git diff --name-only HEAD 2>/dev/null`.split +
              `git ls-files --others --exclude-standard 2>/dev/null`.split
    changed.uniq.select { |path| path.match?(%r{\A(app|lib)/.+\.rb\z}) && File.exist?(path) }
  end

if files.empty?
  puts "No changed Ruby files under app/ or lib/ (compared with #{options[:base]})."
  exit 0
end

# spec/rails_helper.rb starts SimpleCov on every rspec run, not only with
# COVERAGE=1, so running one spec file (or CI's split into non-feature and
# feature runs) replaces the full-suite data. Say where the data comes from and
# warn when it looks partial or older than the code.
tracked = `git ls-files 'app/**/*.rb' 'lib/**/*.rb' 2>/dev/null`.split.size
puts format("Coverage data: %s, %d files (git tracks %d Ruby files under app/ and lib/).",
            Time.at(newest_run).strftime("%Y-%m-%d %H:%M"), coverage.size, tracked)
if tracked.positive? && coverage.size < tracked * 0.95
  puts "WARNING: fewer files than the app has, so this looks like a partial run. Every rspec run rewrites " \
       "the file; rerun the whole suite in one go (COVERAGE=1 bundle exec rspec) before trusting the gaps."
end
stale = files.select { |file| File.exist?(file) && File.mtime(file).to_i > newest_run }
puts "WARNING: changed since the coverage run, so their numbers are out of date: #{stale.join(', ')}" if stale.any?
puts

def ranges(numbers)
  numbers.slice_when { |a, b| b != a + 1 }.map { |run| run.size == 1 ? run.first.to_s : "#{run.first}-#{run.last}" }
end

rows = files.map do |file|
  lines = coverage[File.expand_path(file, root)]
  next [ file, nil, 0, 0, [] ] unless lines

  relevant = lines.each_index.reject { |i| lines[i].nil? }
  missed   = relevant.select { |i| lines[i].zero? }.map { |i| i + 1 }
  percent  = relevant.empty? ? 100.0 : 100.0 * (relevant.size - missed.size) / relevant.size
  [ file, percent, relevant.size, missed.size, missed ]
end

rows.sort_by! { |_, percent| percent || -1 }
width = rows.map { |file, *| file.size }.max

below = 0
rows.each do |file, percent, relevant, missed, lines|
  if percent.nil?
    puts "#{file.ljust(width)}  NOT LOADED   (no spec ran this file, or SimpleCov skips it)"
    below += 1
    next
  end
  flag = percent < options[:min] ? "✗" : "✓"
  below += 1 if percent < options[:min]
  summary = format("%s %s  %6.2f%%  %d/%d lines", flag, file.ljust(width), percent, relevant - missed, relevant)
  summary += "  uncovered: #{ranges(lines).join(', ')}" if lines.any?
  puts summary
end

total_relevant = rows.sum { |row| row[2] }
total_missed   = rows.sum { |row| row[3] }
if total_relevant.positive?
  puts format("\nTotal %.2f%% of %d lines in %d files; %d under %.0f%%.",
              100.0 * (total_relevant - total_missed) / total_relevant, total_relevant, rows.size, below, options[:min])
end
puts "ERB views aren't measured: check their conditions with feature or request specs."
exit(below.zero? ? 0 : 1)
