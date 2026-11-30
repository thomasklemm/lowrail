# frozen_string_literal: true

# The harness's wall loop (80 warm and 20 timed windows of 5 requests, GC on, no GC.start between), printing GC.stat
# deltas over the timed windows: what the extra GC time in blog's branch wall runs is.
#   bundle exec ruby [--zjit] gc_windows.rb APP WORKLOAD   (inside a census copy, BUNDLE_GEMFILE set to its variant)
require_relative "../../census/harness"

name, workload = ARGV
RailsCensus.boot(name)
op = RailsCensus.workloads(name).find { _1.name == workload } or abort "no workload #{workload}"
window = proc { 5.times { op.call.call; RailsCensus.reset_side_effects } }
80.times(&window)
s0 = GC.stat
t0 = GC.total_time
per = Array.new(20) do
  a = GC.stat(:count)
  g = GC.total_time
  window.call
  [GC.stat(:count) - a, ((GC.total_time - g) / 1e6).round(2)]
end
s1 = GC.stat
keys = %i[minor_gc_count major_gc_count total_allocated_objects old_objects remembered_wb_unprotected_objects heap_live_slots
  malloc_increase_bytes oldmalloc_increase_bytes total_freed_pages heap_allocated_pages]
puts "#{RUBY_DESCRIPTION[/\+ZJIT|\+YJIT/] || "interp"} #{ENV["CENSUS_RAILS_SHA"].to_s[0, 10]}: GC ms over 20 windows #{((GC.total_time - t0) / 1e6).round(1)}"
puts "  deltas #{keys.to_h { [_1, s1[_1] - s0[_1]] }}"
puts "  after  #{s1.slice(:old_objects, :remembered_wb_unprotected_objects, :heap_live_slots, :heap_allocated_pages, :old_objects_limit, :remembered_wb_unprotected_objects_limit)}"
puts "  per window [gcs, ms] #{per.inspect}"
puts "  latest #{GC.latest_gc_info.slice(:major_by, :gc_by, :have_finalizer, :immediate_sweep)}"
