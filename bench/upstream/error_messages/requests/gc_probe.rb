# frozen_string_literal: true

# GC per invalid-form request in a census copy: same loop as the harness's wall mode (CENSUS_WALL_CYCLES cycles per
# window), with GC.stat deltas over the timed windows. Not a timing measurement.
#   bundle exec ruby [--zjit] gc_probe.rb APP WORKLOAD   (inside a census copy, BUNDLE_GEMFILE set to its variant)
require_relative "../../census/harness"

name, workload = ARGV
RailsCensus.boot(name)
op = RailsCensus.workloads(name).find { _1.name == workload } or abort "no workload #{workload}"
run = proc { op.call.call; RailsCensus.reset_side_effects }
100.times { 5.times(&run) }
GC.start
s0 = GC.stat
t0 = GC.total_time
n = 500
n.times(&run)
s1 = GC.stat
d = %i[minor_gc_count major_gc_count total_allocated_objects old_objects heap_live_slots oldmalloc_increase_bytes malloc_increase_bytes].to_h { [_1, s1[_1] - s0[_1]] }
latest = GC.latest_gc_info.slice(:major_by, :gc_by, :immediate_sweep)
puts format("%s %s: per request %.1f objects, %.3f ms GC; over %d requests %s; latest %s", RUBY_DESCRIPTION[/\+ZJIT|\+YJIT/] || "interp",
  ENV["CENSUS_RAILS_SHA"].to_s[0, 10], d[:total_allocated_objects].fdiv(n), (GC.total_time - t0) / 1e6 / n, n, d, latest)
