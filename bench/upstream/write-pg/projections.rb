# frozen_string_literal: true

require_relative "../census/harness"

app = ARGV.fetch(0)
RailsCensus.boot(app)
model = app == "lago" ? Organization : Account
first = model.unscoped.arel.projections.first
second = model.unscoped.arel.projections.first
raise unless first.is_a?(Arel::Attributes::Attribute) && first == second
first.name = "changed"
raise if second.name == first.name || model.unscoped.arel.projections.first.name == first.name

counts = Hash.new(0)
probe = Module.new do
  define_method(:[]) do |*args|
    site = caller_locations(1, 1).first
    counts[:columns] += 1 if site.base_label == "build_select" && site.lineno == 2524
    counts[:attributes] += 1
    super(*args)
  end
end
preloads = Module.new do
  define_method(:call) do
    counts[:empty] += 1 if empty?
    counts[:preloads] += 1
    super()
  end
end
ops = RailsCensus.workloads(app)
Arel::Table.prepend(probe)
ActiveRecord::Associations::Preloader.prepend(preloads)
puts "workload\tcolumns\tattributes\tempty\tpreloads"
ops.each do |op|
  2.times do
    counts.clear
    op.call.call
    RailsCensus.reset_side_effects
  end
  puts [op.name, *counts.values_at(:columns, :attributes, :empty, :preloads)].join("\t")
end
