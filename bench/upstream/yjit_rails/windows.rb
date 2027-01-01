# frozen_string_literal: true

# Warms every workload of a census app, then runs each one for a fixed time and records when.
#   ruby [--yjit ...] windows.rb APP OUT.json [CTL_FIFO ACK_FIFO]
# With the FIFOs, `perf record --control` samples only the windows (profile.sh). With a stats build and
# --yjit-trace-exits=COUNTER, each window also keeps the traced sites; counters are kept whenever YJIT is on.
# WARMUP (150 operations each), SECONDS_EACH (4) or OPS_EACH, ONLY (comma-separated names), SETTLE (rounds of 10 until flat, 30).
require_relative "../census/harness"
require_relative "../vm1/jit_stats"

name, output, ctl, ack = ARGV
raise "fresh output required" if File.exist?(output)
RailsCensus.boot(name)
if name == "mastodon" # its 300 posts per 3 hours end a long run; the limiter still does its work with a higher limit
  families = RateLimiter::FAMILIES.transform_values { _1.merge(limit: 1_000_000_000).freeze }.freeze
  RateLimiter.send(:remove_const, :FAMILIES)
  RateLimiter.const_set(:FAMILIES, families)
end
ops = RailsCensus.workloads(name)
if (only = ENV["ONLY"]&.split(","))
  ops = ops.select { only.include?(_1.name) }
end
run = lambda do |op|
  op.call.call
  RailsCensus.reset_side_effects
end
now = -> { Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond) }
perf = lambda do |command|
  next unless ctl
  File.write(ctl, "#{command}\n")
  File.read(ack, 5)
end
compiled = -> { RubyVM::YJIT.enabled? ? RubyVM::YJIT.runtime_stats.slice(:compiled_block_count, :invalidation_count) : nil }
Integer(ENV.fetch("WARMUP", "150")).times { ops.each(&run) }
settled = Integer(ENV.fetch("SETTLE", "30")).times.find do
  before = compiled.call
  10.times { ops.each(&run) }
  before == compiled.call
end
seconds = Float(ENV.fetch("SECONDS_EACH", "4"))
fixed = ENV["OPS_EACH"]&.to_i
GC.start
windows = ops.map do |op|
  sites = VM1.exit_sites
  before = RubyVM::YJIT.enabled? ? VM1.counters : {}
  objects = GC.stat(:total_allocated_objects)
  perf.("enable")
  started = now.call
  count = 0
  if fixed
    fixed.times { run.(op) }
    count = fixed
  else
    limit = started + seconds * 1e9
    while now.call < limit
      run.(op)
      count += 1
    end
  end
  finished = now.call
  perf.("disable")
  after = RubyVM::YJIT.enabled? ? VM1.counters : {}
  { name: op.name, kind: op.kind, count:, started:, finished:, objects: (GC.stat(:total_allocated_objects) - objects).fdiv(count),
    stats: after.to_h { |k, v| [k, (v - before.fetch(k, 0)).fdiv(count)] }.reject { |_, v| v.zero? },
    exit_sites: VM1.exit_sites.filter_map { |k, v| d = v - sites.fetch(k, 0); [k, d.fdiv(count)] if d > 0 }.to_h }
end
File.write(output, JSON.generate(app: name, ruby: RUBY_DESCRIPTION, rails: RailsCensus.rails_sha, settled:, argv: ENV["YR_FLAGS"],
  windows:) + "\n")
puts windows.map { format("%-46s %8.2f ms  %9.0f objects  blocks %s", _1[:name], (_1[:finished] - _1[:started]) / 1e6 / _1[:count], _1[:objects], _1[:stats][:compiled_block_count].to_f) }
