# frozen_string_literal: true

# Divides request time from TD1 probe records (requests-PID.jsonl).
#
#   ruby analyze.rb DIR... [--json OUT] [--routes]
#
# Each DIR holds one run's server records. Per run: mean server time per
# request and its division into categories. GC time (GC.stat(:time), ms per
# request) lands inside whatever category was running; it is moved to its
# own row in proportion to each category's allocated objects (an
# approximation: allocation drives GC). JIT compile time is moved out in
# proportion to category time. The database row is split into time off CPU
# (waiting for PostgreSQL) and the driver's own CPU (for SQLite: the engine).
require "json"

LABELS = {
  "rack" => "Rack, middleware, Puma app call (residual)", "routing" => "Routing (recognition)",
  "controller" => "Controller (actions, filters)", "view" => "View rendering", "url" => "URL generation",
  "serialize" => "Serialization (AMS, JSON encode)", "ar" => "Active Record, Ruby side", "pool" => "Connection pool checkout",
  "db_wait" => "Database, off CPU (wait)", "db_cpu" => "Database driver, on CPU", "cache" => "Rails.cache, Ruby side",
  "redis" => "Redis calls", "log" => "Logging", "jobs" => "Job enqueue", "gc" => "GC", "jit" => "JIT compile", "gvl" => "GVL wait (all categories)",
}.freeze
ORDER = %w[rack routing controller ar db_wait db_cpu pool view url serialize cache redis log jobs gc jit gvl].freeze

def load_dir(dir)
  Dir[File.join(dir, "requests-*.jsonl")].flat_map { |f| File.readlines(f).map { JSON.parse(_1) } }
end

def divide(rows)
  n = rows.size.to_f
  sum = Hash.new(0.0)
  rows.each do |r|
    cats = r["cats"].transform_values(&:to_f)
    allocs = r["cat_alloc"].reject { |c, _| c == "db" }
    total_alloc = allocs.values.sum.to_f
    gc = r["gc_ms"] * 1e6
    jit = r["jit"].to_f
    wall = r["wall"].to_f
    # GVL wait moves out of the category it happened in (records without
    # cat_gvl, from before the per-category split, keep it inside).
    gvl_cats = r.fetch("cat_gvl", {})
    gvl_cats.each { |c, v| cats[c] = cats.fetch(c, 0.0) - v }
    db = cats.delete("db") || 0.0
    db_cpu = [r["db_cpu"].to_f, db].min
    cats["db_wait"] = db - db_cpu
    cats["db_cpu"] = db_cpu
    # GC by allocation share, JIT compile by time share. The driver rows keep
    # their time: GC is charged to the Ruby categories, whose allocations
    # (results, records) drive it.
    cats.each_key do |c|
      next if c.start_with?("db_")
      cats[c] -= gc * (total_alloc > 0 ? allocs.fetch(c, 0) / total_alloc : 0)
    end
    ruby_time = cats.reject { |c, _| c.start_with?("db_") }.values.sum
    cats.each_key { |c| cats[c] -= jit * (cats[c] / ruby_time) unless c.start_with?("db_") || ruby_time <= 0 }
    cats["gc"] = gc
    cats["jit"] = jit
    cats["gvl"] = gvl_cats.values.sum.to_f
    gvl_cats.each { |c, v| sum["gvl_by:#{c}"] += v }
    cats.each { |c, v| sum[c] += v }
    sum["wall"] += wall
    sum["cpu"] += r["cpu"]
    sum["gvl_req"] += r["gvl"].to_f
    sum["alloc"] += r["alloc"]
    sum["db_calls"] += r["db_calls"]
    sum["client"] += r["client_lat"].to_f
    sum["gc_count"] += r["gc"]
    sum["major"] += r["major"]
  end
  sum.transform_values { _1 / n }.merge("n" => rows.size)
end

if $PROGRAM_NAME == __FILE__
  dirs = ARGV.reject { _1.start_with?("--") }
  json_out = ARGV.index("--json") && ARGV[ARGV.index("--json") + 1]
  dirs.delete(json_out)
  results = {}
  dirs.each do |dir|
    rows = load_dir(dir).select { _1["status"].to_i < 400 && !_1["route"].start_with?("setup ") }
    overall = divide(rows)
    routes = rows.group_by { _1["route"] }.transform_values { divide(_1) }
    results[dir] = { "overall" => overall, "routes" => routes }
    ms = ->(ns) { format("%.2f", ns / 1e6) }
    puts "## #{dir} (#{overall["n"]} requests)"
    puts
    puts "Mean server time #{ms.(overall["wall"])} ms, thread CPU #{ms.(overall["cpu"])} ms, GVL wait #{ms.(overall["gvl_req"])} ms, " \
      "#{overall["alloc"].round} objects, #{format("%.1f", overall["db_calls"])} driver calls, #{format("%.3f", overall["gc_count"])} GCs " \
      "(#{format("%.4f", overall["major"])} major) per request"
    puts
    puts "| Category | ms/request | Share |"
    puts "| --- | ---: | ---: |"
    ORDER.each do |c|
      v = overall[c] || 0
      puts "| #{LABELS.fetch(c)} | #{ms.(v)} | #{format("%.1f%%", 100 * v / overall["wall"])} |"
    end
    accounted = ORDER.sum { overall[_1] || 0 }
    puts "| (check: sum of rows / wall) | #{ms.(accounted)} | #{format("%.1f%%", 100 * accounted / overall["wall"])} |"
    puts
    next unless ARGV.include?("--routes")
    puts "| Route | n | ms | " + ORDER.map { _1 }.join(" | ") + " |"
    puts "| --- | ---: | ---: | " + ORDER.map { "---:" }.join(" | ") + " |"
    routes.sort_by { -_2["wall"] * _2["n"] }.each do |name, d|
      puts "| #{name} | #{d["n"]} | #{ms.(d["wall"])} | " + ORDER.map { format("%.0f%%", 100 * (d[_1] || 0) / d["wall"]) }.join(" | ") + " |"
    end
    puts
  end
  File.write(json_out, JSON.pretty_generate(results)) if json_out
end
