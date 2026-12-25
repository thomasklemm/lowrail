# frozen_string_literal: true

# The division tables of request-time-division.md from a TD1 runs directory:
# per app, one column per mode (runs a and b pooled), plus the A/A ratio of
# each mode (b over a, same request sequence) and the host canary.
#
#   ruby tables.rb RUNS/division [--json OUT]
require "json"
require_relative "analyze"
dir = ARGV.fetch(0)
json_out = ARGV.index("--json") && ARGV[ARGV.index("--json") + 1]

def rows(run)
  Dir[File.join(run, "server", "requests-*.jsonl")].flat_map { |f| File.readlines(f).map { JSON.parse(_1) } }
    .select { _1["status"].to_i < 400 && !_1["route"].start_with?("setup ") }
end

apps = Dir[File.join(dir, "*-*-[ab]")].map { File.basename(_1)[/\A(.+)-(zjit|yjit|interp)-[ab]\z/, 1] }.uniq.sort
modes = %w[zjit yjit interp]
out = {}
apps.each do |app|
  cols = modes.to_h do |mode|
    a, b = %w[a b].map { rows(File.join(dir, "#{app}-#{mode}-#{_1}")) }
    pooled = divide(a + b)
    aa = (b.sum { _1["wall"] }.to_f / b.size) / (a.sum { _1["wall"] }.to_f / a.size)
    canary = %w[a b].flat_map { JSON.parse(File.read(File.join(dir, "#{app}-#{mode}-#{_1}", "meta.json")))["canary_ms"] || [] }
    [mode, pooled.merge("aa" => aa, "canary" => canary)]
  end
  out[app] = cols
  puts "### #{app}"
  puts
  puts "| | " + modes.map { "#{_1} ms | share" }.join(" | ") + " |"
  puts "| --- | " + modes.map { "---: | ---:" }.join(" | ") + " |"
  ORDER.each do |c|
    puts "| #{LABELS.fetch(c)} | " + modes.map { |m| v = cols[m][c] || 0; format("%.2f | %.1f%%", v / 1e6, 100 * v / cols[m]["wall"]) }.join(" | ") + " |"
  end
  puts "| **Server time per request** | " + modes.map { |m| format("**%.2f** | 100%%", cols[m]["wall"] / 1e6) }.join(" | ") + " |"
  puts "| Thread CPU time | " + modes.map { |m| format("%.2f | %.1f%%", cols[m]["cpu"] / 1e6, 100 * cols[m]["cpu"] / cols[m]["wall"]) }.join(" | ") + " |"
  puts
  puts "Per request: " + modes.map { |m| c = cols[m]; format("%s %d objects, %.1f driver calls, %.3f GCs", m, c["alloc"], c["db_calls"], c["gc_count"]) }.join("; ") + "."
  puts "A/A (run b over run a, same request sequence): " + modes.map { |m| format("%s %.3f", m, cols[m]["aa"]) }.join(", ") +
    ". Host canary (ms, before and after each run): " + modes.map { |m| "#{m} #{cols[m]["canary"].join("/")}" }.join(", ") + "."
  puts
end
File.write(json_out, JSON.pretty_generate(out)) if json_out
