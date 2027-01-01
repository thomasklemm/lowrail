# ZSR1 harness: ZSR_WARMUP iterations, then ZSR_ITRS measured; objects per iteration, reuse counter, times.
require_relative "../lib/harness"
def zsr_jit
  return {} unless defined?(RubyVM::ZJIT) && RubyVM::ZJIT.enabled?
  s = RubyVM::ZJIT.stats
  { "reused" => s[:splat_rest_reused], "caller_splat" => s[:caller_splat_optimized], "send" => s[:iseq_optimized_send_count],
    "compiled" => s[:compiled_iseq_count], "side_exits" => s[:compiled_side_exit_count], "inval_ns" => s[:invalidation_time_ns] }.compact
end
def run_benchmark(_hint, **, &block)
  w = Integer(ENV.fetch("ZSR_WARMUP")); n = Integer(ENV.fetch("ZSR_ITRS"))
  w.times(&block)
  a = zsr_jit; o = GC.stat(:total_allocated_objects); g = GC.stat(:count)
  times = Array.new(n) { t = Process.clock_gettime(Process::CLOCK_MONOTONIC); block.call; Process.clock_gettime(Process::CLOCK_MONOTONIC) - t }
  o = GC.stat(:total_allocated_objects) - o; b = zsr_jit
  require "json"
  File.write(ENV.fetch("ZSR_JSON"), JSON.generate("ruby" => RUBY_DESCRIPTION, "warmup" => w, "itrs" => n, "objects_per_itr" => o / n.to_f,
    "jit_delta" => b.to_h { |k, v| [k, v - a[k]] }, "gcs" => GC.stat(:count) - g, "times" => times) + "\n")
end
