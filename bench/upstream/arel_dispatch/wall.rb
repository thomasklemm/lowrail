# frozen_string_literal: true

require_relative "../census/harness"
app, path = ARGV
RailsCensus.boot(app)
ops = RailsCensus.workloads(app).select { ENV.fetch("PAGES").split(",").include?(_1.name) }
raise if ops.empty?
def counters
  if RubyVM::YJIT.enabled?
    RubyVM::YJIT.runtime_stats.fetch_values(:compiled_iseq_count, :compiled_block_count, :invalidation_count)
  elsif RubyVM::ZJIT.enabled?
    RubyVM::ZJIT.stats.fetch_values(:compiled_iseq_count, :failed_iseq_count, :invalidation_time_ns)
  else
    []
  end
end

samples = []
100.times do |i|
  ops.rotate(i).each do |op|
    GC.start
    GC.disable
    before = counters
    gc = GC.count
    start = Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond)
    3.times { op.call.call; RailsCensus.reset_side_effects }
    elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond) - start
    after = counters
    raise unless gc == GC.count
    GC.enable
    samples << { workload: op.name, warm: i < 70, ns: elapsed, before: before, after: after }
  end
end
File.write(path, JSON.generate(app: app, rails: RailsCensus.rails_sha, ruby: RUBY_DESCRIPTION,
  mode: RailsCensus.mode, calls: 3, samples: samples))
