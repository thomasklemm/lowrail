# OO1 request-level cohort: whole census requests on Rails main against the OO1 branch, through script/upstream-bench
# with --gems "" (body-numbers.md). UPSTREAM_BENCH_TREE is the Rails checkout of the side; the app is a census copy
# bundled for both commits (setup, then variants.rb). Env: OO1_CORPUS (census-oo1 or census-oo1z), OO1_APP,
# OO1_ONLY (workload names, comma-separated, or * for all).
tree = ENV.fetch("UPSTREAM_BENCH_TREE")
sha = `git -C #{tree} rev-parse HEAD`.strip
app = ENV.fetch("OO1_APP")
dir = File.expand_path("../../../.corpus/#{ENV.fetch("OO1_CORPUS")}-#{app}", __dir__)
suffix = RUBY_PATCHLEVEL < 0 ? "-ruby-#{RUBY_REVISION[0, 10]}" : ""
mode = if defined?(RubyVM::ZJIT) && RubyVM::ZJIT.enabled? then "zjit"
elsif RubyVM::YJIT.enabled? then "yjit"
else "interpreter"
end
ENV.update("BUNDLE_GEMFILE" => File.join(dir, "Gemfile.census-#{sha[0, 12]}#{suffix}"), "BUNDLE_FROZEN" => "true",
  "CENSUS_RAILS_SHA" => sha, "CENSUS_MODE" => mode, "APP_HOST" => "localhost")
Dir.chdir(dir)
require "bundler/setup"
require File.expand_path("../census/harness", __dir__)

RailsCensus.boot(app)
only = ENV.fetch("OO1_ONLY").split(",")
ops = RailsCensus.workloads(app)
ops = ops.select { only.include?(_1.name) } unless only == ["*"]
raise "workloads not found: #{only - ops.map(&:name)}" unless only == ["*"] || ops.size == only.size
ops.each do |op|
  UpstreamBench.report("#{app} #{op.name}") { op.call.call; RailsCensus.reset_side_effects }
end
