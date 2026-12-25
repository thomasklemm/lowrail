# frozen_string_literal: true

# Off-CPU and GVL view of TD1 runs under multi-threaded Puma.
#
#   ruby gvl_report.rb RUN... [--json OUT]
#
# Per run: throughput, client latency against server time (the difference is
# time queued before the app call: Puma's accept and reactor, plus the
# network), and per request the mean and p99 of GVL wait, connection-pool
# checkout, database wait off CPU (driver wall time minus its CPU and minus
# its GVL wait) and Redis, with GVL wait split by the category it happened in.
require "json"

def pct(list, q) = list.empty? ? 0 : list.sort[(q * (list.size - 1)).round]

def load_run(dir)
  server = Dir[File.join(dir, "server", "requests-*.jsonl")].flat_map { |f| File.readlines(f).map { JSON.parse(_1) } }
    .reject { _1["route"].start_with?("setup ") }
  client = File.readlines(File.join(dir, "driver.jsonl")).map { JSON.parse(_1) }
  [server, client, JSON.parse(File.read(File.join(dir, "meta.json")))]
end

json_out = ARGV.index("--json") && ARGV[ARGV.index("--json") + 1]
runs = ARGV.reject { _1.start_with?("--") || _1 == json_out }
report = {}
runs.each do |dir|
  server, client, meta = load_run(dir)
  ms = ->(ns) { ns / 1e6 }
  span = (client.map { _1["t0"] + _1["lat"] }.max - client.map { _1["t0"] }.min) / 1e9
  per = ->(&f) { server.map(&f) }
  db_wait = per.() { |r| r["cats"].fetch("db", 0) - r["db_cpu"] - r.fetch("cat_gvl", {}).fetch("db", 0) }
  gvl_by = Hash.new(0.0)
  server.each { |r| r.fetch("cat_gvl", {}).each { |c, v| gvl_by[c] += v } }
  row = {
    "threads" => meta["threads"], "workers" => meta["workers"], "clients" => meta["concurrency"], "mode" => meta["mode"],
    "requests" => server.size, "throughput_rps" => (client.size / span).round(1),
    "client_ms" => { "mean" => ms.(client.sum { _1["lat"] } / client.size), "p50" => ms.(pct(client.map { _1["lat"] }, 0.5)), "p99" => ms.(pct(client.map { _1["lat"] }, 0.99)) },
    "server_ms" => { "mean" => ms.(per.() { _1["wall"] }.sum / server.size), "p50" => ms.(pct(per.() { _1["wall"] }, 0.5)), "p99" => ms.(pct(per.() { _1["wall"] }, 0.99)) },
    "cpu_ms" => ms.(per.() { _1["cpu"] }.sum / server.size),
    "gvl_ms" => { "mean" => ms.(per.() { _1["gvl"].to_i }.sum / server.size), "p50" => ms.(pct(per.() { _1["gvl"].to_i }, 0.5)), "p99" => ms.(pct(per.() { _1["gvl"].to_i }, 0.99)) },
    "pool_ms" => { "mean" => ms.(per.() { _1["cats"].fetch("pool", 0) }.sum / server.size), "p99" => ms.(pct(per.() { _1["cats"].fetch("pool", 0) }, 0.99)) },
    "db_wait_ms" => { "mean" => ms.(db_wait.sum / server.size), "p99" => ms.(pct(db_wait, 0.99)) },
    "redis_ms" => ms.(per.() { _1["cats"].fetch("redis", 0) - _1.fetch("cat_gvl", {}).fetch("redis", 0) }.sum / server.size),
    "gvl_by_category_ms" => gvl_by.sort_by { -_2 }.to_h { [_1, ms.(_2 / server.size)] },
  }
  row["queued_ms"] = row["client_ms"]["mean"] - row["server_ms"]["mean"]
  report[dir] = row
  f = ->(x) { format("%.2f", x) }
  puts "## #{dir}"
  puts
  puts "#{meta["mode"]}, #{meta["workers"]} workers x #{meta["threads"]} threads, #{meta["concurrency"]} clients: " \
    "#{row["requests"]} requests, #{row["throughput_rps"]} req/s"
  puts
  puts "| Per request | mean ms | p50 ms | p99 ms | share of server time |"
  puts "| --- | ---: | ---: | ---: | ---: |"
  sv = row["server_ms"]["mean"]
  puts "| Client latency | #{f.(row["client_ms"]["mean"])} | #{f.(row["client_ms"]["p50"])} | #{f.(row["client_ms"]["p99"])} | |"
  puts "| Queued before the app call | #{f.(row["queued_ms"])} | | | |"
  puts "| Server time | #{f.(sv)} | #{f.(row["server_ms"]["p50"])} | #{f.(row["server_ms"]["p99"])} | 100% |"
  puts "| Thread CPU | #{f.(row["cpu_ms"])} | | | #{format("%.1f%%", 100 * row["cpu_ms"] / sv)} |"
  puts "| GVL wait | #{f.(row["gvl_ms"]["mean"])} | #{f.(row["gvl_ms"]["p50"])} | #{f.(row["gvl_ms"]["p99"])} | #{format("%.1f%%", 100 * row["gvl_ms"]["mean"] / sv)} |"
  puts "| Database wait (off CPU, GVL wait excluded) | #{f.(row["db_wait_ms"]["mean"])} | | #{f.(row["db_wait_ms"]["p99"])} | #{format("%.1f%%", 100 * row["db_wait_ms"]["mean"] / sv)} |"
  puts "| Connection pool checkout | #{f.(row["pool_ms"]["mean"])} | | #{f.(row["pool_ms"]["p99"])} | #{format("%.1f%%", 100 * row["pool_ms"]["mean"] / sv)} |"
  puts "| Redis (GVL wait excluded) | #{f.(row["redis_ms"])} | | | #{format("%.1f%%", 100 * row["redis_ms"] / sv)} |"
  puts
  puts "GVL wait by category (ms per request): " + row["gvl_by_category_ms"].map { "#{_1} #{f.(_2)}" }.join(", ")
  puts
end
File.write(json_out, JSON.pretty_generate(report)) if json_out
