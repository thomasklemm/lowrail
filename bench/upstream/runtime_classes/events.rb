# frozen_string_literal: true

# Events per operation that create classes, clear method, constant or refinement caches, add shape variations or
# invalidate JIT code, with the Ruby frames that caused them. Needs the Ruby built with events.patch. Runs inside a
# census app copy (events.sh): warms every workload, then logs EVENTS_OPS operations of each.
#   ruby [--yjit|--zjit] events.rb APP OUT_DIR
require_relative "../census/harness"
require "zlib"

name, out = ARGV
raise "fresh output required" if Dir.exist?(out)
abort "Ruby without events.patch" unless RubyVM.respond_to?(:event_log=)
RailsCensus.boot(name)
ops = RailsCensus.workloads(name)
warmup = Integer(ENV.fetch("CENSUS_WARMUP", "50"))
count = Integer(ENV.fetch("EVENTS_OPS", "20"))
ops.each { |op| warmup.times { op.call.call; RailsCensus.reset_side_effects } }
FileUtils.mkdir_p(out)
index = ops.each_with_index.map do |op, i|
  # A round of the whole mix first, so state one workload leaves behind settles.
  op.call.call
  RailsCensus.reset_side_effects
  file = File.join(out, "#{i}.tsv")
  RubyVM.event_log = file
  count.times { op.call.call; RailsCensus.reset_side_effects }
  RubyVM.event_log = nil
  { index: i, workload: op.name, kind: op.kind }
end
File.write(File.join(out, "index.json"), JSON.pretty_generate(app: name, ruby: RUBY_DESCRIPTION, mode: RailsCensus.mode,
  rails: RailsCensus.rails_sha, warmup: warmup, ops: count, workloads: index) + "\n")
