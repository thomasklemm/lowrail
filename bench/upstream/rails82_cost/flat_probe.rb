# Per operation: code compiled in each window of 10 calls after 200 warmup calls, natively under YJIT.
require_relative "../census/harness"
app, out = ARGV
RailsCensus.boot(app)
c = -> { RubyVM::YJIT.runtime_stats.values_at(:compiled_iseq_count, :compiled_block_count, :invalidation_count) }
RailsCensus.workloads(app).each do |op|
  run = -> { op.call.call; RailsCensus.reset_side_effects }
  t = Time.now; 200.times { run.call }
  w = Array.new(40) { GC.start; b = c.call; 10.times { run.call }; c.call.zip(b).map { _1 - _2 } }
  flat3 = w.each_cons(3).find_index { |x| x.flatten.all?(&:zero?) }
  puts "%-45s first 3 flat at %s, nonflat of last 20: %d, total last 20 %s, %.1fs" % [op.name, flat3.inspect, w.last(20).count { |x| x.any?(&:positive?) }, w.last(20).transpose.map(&:sum).inspect, Time.now - t]
end
s = RubyVM::YJIT.runtime_stats; puts s.slice(:compiled_iseq_count, :code_region_size, :code_gc_count, :yjit_alloc_size)
