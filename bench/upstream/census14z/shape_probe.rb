# frozen_string_literal: true

# Which ivar lists (shapes) reach Arel's collectors in a census app: runs every workload 20 times after 20 warmup
# operations and counts, per class, the receiver's instance_variables at Composite#<< and SQLString#<<.
#   (in .corpus/censusz14-APP, census env) bundle exec ruby shape_probe.rb APP OUT_JSON
require_relative "../census/harness"
app, out = ARGV
RailsCensus.boot(app)
ops = RailsCensus.workloads(app)
ops.each { |op| 20.times { op.call.call; RailsCensus.reset_side_effects } }
COUNTS = Hash.new(0)
probe = Module.new do
  def <<(str)
    COUNTS[[self.class.name, instance_variables.join(",")]] += 1
    super
  end
end
Arel::Collectors::Composite.prepend(probe)
Arel::Collectors::SQLString.prepend(probe)
ops.each { |op| 20.times { op.call.call; RailsCensus.reset_side_effects } }
File.write(out, JSON.pretty_generate(app: app, ops: ops.size * 20,
  shapes: COUNTS.sort_by { -_2 }.map { |(k, iv), n| { class: k, ivars: iv, per_op: (n.fdiv(ops.size * 20)).round(2) } }) + "\n")
