# ruby-bench harness for PCC1 (copied to ruby-bench's harness/pcc.rb; HARNESS=pcc).
#   PCC_KIND=wall  : PCC_WARMUP iterations, then PCC_ITRS timed ones (GC on, as harness/default.rb), with the
#                    JIT's compile counters read around every timed iteration (JIT-flat gate).
#   PCC_KIND=cg    : PCC_WARMUP iterations, then Callgrind collects PCC_ITRS iterations (needs bench/callgrind.c's
#                    extension as lowrail_callgrind, run under valgrind --instr-atstart=no); PCC_CG_NOGC=1 leaves
#                    GC segments out of the count.
#   PCC_KIND=count : PCC_WARMUP iterations, then RubyVM.protected_sends (count.patch) over PCC_ITRS iterations.
# Writes PCC_JSON.
require_relative "../lib/harness"


PCC_KIND = ENV.fetch("PCC_KIND")
PCC_WARMUP = Integer(ENV.fetch("PCC_WARMUP"))
PCC_ITRS = Integer(ENV.fetch("PCC_ITRS"))

def pcc_jit_counters
  if defined?(RubyVM::ZJIT) && RubyVM::ZJIT.enabled?
    s = RubyVM::ZJIT.stats
    { "zjit_compiled_iseqs" => s[:compiled_iseq_count], "zjit_side_exits" => s[:compiled_side_exit_count],
      "zjit_invalidation_ns" => s[:invalidation_time_ns] }.compact
  elsif defined?(RubyVM::YJIT) && RubyVM::YJIT.enabled?
    s = RubyVM::YJIT.runtime_stats
    { "yjit_compiled_iseqs" => s[:compiled_iseq_count], "yjit_compiled_blocks" => s[:compiled_block_count],
      "yjit_invalidations" => s[:invalidation_count] }.compact
  else
    {}
  end
end

def pcc_clock = Process.clock_gettime(Process::CLOCK_MONOTONIC)

def run_benchmark(_hint, **, &block)
  out = { "kind" => PCC_KIND, "ruby" => RUBY_DESCRIPTION, "warmup" => PCC_WARMUP, "itrs" => PCC_ITRS,
          "gc_heap_init" => ENV["RUBY_GC_HEAP_INIT_BYTES"], "cg_nogc" => ENV["PCC_CG_NOGC"] == "1" }
  warm = []
  warm_jit = [pcc_jit_counters]
  PCC_WARMUP.times { t = pcc_clock; block.call; warm << pcc_clock - t; warm_jit << pcc_jit_counters }
  out["warmup_times"] = warm
  # JIT-flat gate as script/census --wall: the counters (the census's set) don't move over the last six warm-up
  # iterations nor over the timed ones.
  out["warm_jit"] = warm_jit
  case PCC_KIND
  when "wall"
    times = []
    jit = []
    gc0 = GC.stat(:count)
    PCC_ITRS.times do
      c0 = pcc_jit_counters
      t = pcc_clock
      block.call
      times << pcc_clock - t
      c1 = pcc_jit_counters
      jit << c1.to_h { |k, v| [k, v - c0.fetch(k)] }
    end
    out.merge!("times" => times, "jit_deltas" => jit, "gc_count" => GC.stat(:count) - gc0,
               "jit_after" => pcc_jit_counters)
  when "cg"
    require "lowrail_callgrind"
    gc0 = GC.stat(:count)
    c0 = pcc_jit_counters
    LowrailCallgrindBench.start(ENV["PCC_CG_NOGC"] == "1") # true: GC segments are not collected
    PCC_ITRS.times(&block)
    segments = LowrailCallgrindBench.finish
    c1 = pcc_jit_counters
    out.merge!("gc_segments" => segments, "gc_count" => GC.stat(:count) - gc0,
               "jit_delta" => c1.to_h { |k, v| [k, v - c0.fetch(k)] }, "jit_after" => c1)
  when "count"
    RubyVM.protected_sends(true)
    PCC_ITRS.times(&block)
    sites = RubyVM.protected_sends(false)
    out["sites"] = sites.map do |path, line, label, callee, type, ok, denied|
      { "path" => path, "line" => line, "label" => label, "callee" => callee, "def_type" => type, "ok" => ok,
        "denied" => denied }
    end
    out["per_itr"] = out["sites"].sum { _1["ok"] + _1["denied"] } / PCC_ITRS.to_f
  else
    abort "PCC_KIND #{PCC_KIND}?"
  end
  require "json" # after Bundler.setup, so the Gemfile's json version wins
  File.write(ENV.fetch("PCC_JSON"), JSON.pretty_generate(out) + "\n")
end
