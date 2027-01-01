require_relative "../lib/harness"

# ruby-bench harness for cg-warm.sh (copy to harness/cgwarm.rb): instructions of warm iterations under Callgrind.
# After WARMUP_ITRS and the JIT-flat gate (docs/bench.md), an empty window and CG_WINDOWS windows of CG_ITRS
# iterations; garbage collection is left out of the counts (bench/callgrind.c) and its number is recorded.
def cg_jit = RubyVM::ZJIT.stats.slice(:compiled_iseq_count, :compiled_side_exit_count, :invalidation_time_ns)

def run_benchmark(_num_itrs_hint, **)
  require "lowrail_callgrind"
  puts RUBY_DESCRIPTION
  itrs = Integer(ENV.fetch("CG_ITRS", 2))
  Integer(ENV.fetch("WARMUP_ITRS", 100)).times { yield }
  last, flat, tries = cg_jit, 0, 0
  while flat < 2 && tries < 30
    itrs.times { yield }
    now = cg_jit
    flat = now == last ? flat + 1 : 0
    last = now
    tries += 1
  end
  3.times { GC.start }
  LowrailCallgrindBench.start(true)
  LowrailCallgrindBench.finish
  Integer(ENV.fetch("CG_WINDOWS", 3)).times do |w|
    3.times { GC.start }
    gc, jit = GC.count, cg_jit
    LowrailCallgrindBench.start(true)
    itrs.times { yield }
    LowrailCallgrindBench.finish
    puts "WINDOW #{w} itrs=#{itrs} gcs=#{GC.count - gc} jit_unchanged=#{cg_jit == jit} flat=#{flat == 2} tries=#{tries}"
  end
  puts "ZSTATS #{RubyVM::ZJIT.stats.slice(:compiled_iseq_count, :failed_iseq_count, :code_region_bytes, :side_exit_count)}"
end
