# frozen_string_literal: true

# Census 8's CPU harness, except that a JIT window that compiled something is measured again, up to 25 times.
# The result is the first flat window, else the last one (jit_flat false); rejected windows are kept.
require_relative "../census8/cpu_harness"

module RetryUntilFlat
  NEVER_FLAT = ["GET case contacts"].freeze # casa; compiles new code on every call, see flat_probe.rb

  def cpu_measure(op, reset: true)
    warmup = ENV["CENSUS_WARMUP"]
    rejected = []
    loop do
      row = super
      return row.merge(rejected: rejected) if row[:jit_flat] || rejected.size + 1 >= (NEVER_FLAT.include?(op.name) ? 2 : 25)
      rejected << row.slice(:ir_per_op, :objects_per_op, :warmup, :jit_delta)
      ENV["CENSUS_WARMUP"] = "0"
    end
  ensure
    ENV["CENSUS_WARMUP"] = warmup
  end
end
RailsCensus.singleton_class.prepend(RetryUntilFlat)

command, name, output = ARGV
# rubygems' windows are flat unsampled, but each sampled one compiled a few blocks. So practically unsampled: totals, no methods.
ENV["CENSUS_CPU_INTERVAL"] = (1 << 28).to_s if name == "rubygems" && RubyVM::YJIT.enabled?
RailsCensus.boot(name)
abort "usage: cpu_harness.rb profile APP NEW_JSON" unless command == "profile"
RailsCensus.cpu_profile(name, output)
