# frozen_string_literal: true

# ruby workers.rb extra/boot extra/slots extra/warm
require "json"

def prices(run)
  first, cycle = run.fetch("workloads")
  methods = [first, cycle].flat_map { _1.fetch("methods") }
  am = "ActiveModel::AttributeMethods::ClassMethods#define_attribute_methods"
  [first.fetch("ir_per_op"), first.fetch("ir_per_op") + cycle.fetch("ir_per_op"),
    methods.sum { _1["method"] == am ? _1.fetch("incl_ir_per_op") : 0 },
    methods.sum { _1["method"].end_with?("AttributeMethodPattern#method_name") ? _1.fetch("self_ir_per_op") : 0 },
    methods.sum { _1["method"].end_with?("#compilable_by_slot?") ? _1.fetch("incl_ir_per_op") : 0 }]
end

puts "group\tapp\twindow\told_M\tmain_M\tdelta_M\tmax_aa_M\tdelta_pct\tmax_aa_pct"
ARGV.each do |dir|
  Dir["#{dir}/*-m.json"].sort.each do |path|
    app = File.basename(path, "-m.json")
    runs = %w[old old2 m m2].map { |label| JSON.parse(File.read("#{dir}/#{app}-#{label}.json")) }
    abort "different Ruby pins" unless runs.map { _1.fetch("ruby") }.uniq.one?
    runs.map { prices(_1) }.transpose.zip(%w[first first+cycle generation names eligibility]).each do |values, name|
      a, b, x, y = values.map { _1 / 1e6 }
      old, main = (a + b) / 2, (x + y) / 2
      aa = [(a - b).abs, (x - y).abs].max
      row = [old, main, main - old, aa]
      row += [100 * (main - old) / old, 100 * aa / old] unless old.zero?
      puts [File.basename(dir), app, name, *row.map { "%.3f" % _1 }].join("\t")
    end
  end
end
