# SQL per writebook GET book on the OO1 corpus copy, with the census harness's sql_shape control and a per-request
# count, cold (Redis cache emptied before boot, first requests) and warm (after OO1 v3's 100 warm-up requests).
#   ruby sql_count.rb CORPUS_DIR SHA   (CENSUS_LOGGING=generated, Redis db 0 flushed by the caller)
require "json"
dir, sha = ARGV
ENV.update("BUNDLE_GEMFILE" => File.join(dir, "Gemfile.census-#{sha[0, 12]}"), "BUNDLE_FROZEN" => "true",
  "CENSUS_RAILS_SHA" => sha, "CENSUS_MODE" => "interpreter", "APP_HOST" => "localhost")
Dir.chdir(dir)
require "bundler/setup"
require "/home/user/workspace/repo/bench/upstream/census/harness"
RailsCensus.boot("writebook")
op = RailsCensus.workloads("writebook").find { _1.name == "GET book" }
stmts = []
t = Thread.current
ActiveSupport::Notifications.subscribe("sql.active_record") do |*, p|
  next if p[:name] == "SCHEMA" || !Thread.current.equal?(t)
  stmts << [p[:cached] ? :cache : :db, p[:name], p[:sql].to_s.gsub(/\s+/, " ")[0, 140]]
end
cache_ops = Hash.new(0)
ActiveSupport::Notifications.subscribe(/\Acache_(read|write|fetch_hit|read_multi|generate|write_multi)\.active_support\z/) do |name, *, p|
  next unless Thread.current.equal?(t)
  cache_ops[[name, (p[:hit] if p.key?(:hit))]] += 1
end
request = lambda do
  stmts.clear; cache_ops.clear
  status = op.call.call
  RailsCensus.reset_side_effects
  { db: stmts.count { _1[0] == :db }, cached: stmts.count { _1[0] == :cache },
    cache_ops: cache_ops.map { |(n, h), c| "#{n}#{h.nil? ? "" : "(hit=#{h})"} x#{c}" }, statements: stmts.dup }
end
out = { ruby: RUBY_DESCRIPTION, rails: Rails.gem_version.to_s, sha: sha, logging: ENV["CENSUS_LOGGING"],
  cache_store: Rails.cache.class.name, ar_logger: ActiveRecord::Base.logger&.level,
  redis_keys_at_boot: Rails.cache.redis.with { _1.call("DBSIZE") } }
out[:cold] = 3.times.map { request.call }
98.times { request.call } # 101 requests before the warm ones
out[:warm_after] = 101
out[:warm] = 3.times.map { request.call }
out[:sql_shape_warm] = RailsCensus.sql_shape(op)
out[:redis_keys_after] = Rails.cache.redis.with { _1.call("DBSIZE") }
$stdout.puts JSON.pretty_generate(out)
