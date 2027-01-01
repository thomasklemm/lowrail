# frozen_string_literal: true

# One workload of a census app, as objects or Callgrind instructions per operation, with the census harness unchanged.
# Run by request_ir.sh inside the app's census copy: ruby request_ir.rb objects|callgrind APP WORKLOAD OUT.json
require_relative "../census/harness"
kind, app, workload, out = ARGV
RailsCensus.singleton_class.prepend(Module.new do
  define_method(:workloads) { |name| super(name).select { |op| op.name == workload }.tap { |ops| raise "no workload #{workload}" unless ops.one? } }
end)
RailsCensus.boot(app)
if kind == "callgrind"
  RailsCensus.callgrind(app, out)
else
  op = RailsCensus.workloads(app).first
  run = -> { op.call.call; RailsCensus.reset_side_effects }
  100.times { run.call }
  GC.start
  GC.disable
  counts = [50, 100].map { |n| a = GC.stat(:total_allocated_objects); n.times { run.call }; GC.stat(:total_allocated_objects) - a }
  File.write(out, JSON.generate(workload: workload, ruby: RUBY_DESCRIPTION, i18n: Gem.loaded_specs["i18n"].full_gem_path[/i18n-\h+\z/], objects: (counts[1] - counts[0]) / 50.0) + "\n")
end
