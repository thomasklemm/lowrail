# frozen_string_literal: true

require "json"
require "zlib"

%w[interpreter yjit].each do |mode|
  twins = %w[c14m c14m2].map do |label|
    path = "docs/upstream/data/rails-main-census-14/labels/#{label}-#{mode}.json.gz"
    label = Zlib::GzipReader.open(path) { JSON.parse(_1.read) }
    puts [mode, label.fetch("label"), label.fetch("min_ir")].join("\t")
    rows = {}
    label.fetch("runs").each do |run|
      run.fetch("workloads").each do |w|
        next unless w.fetch("jit_flat")
        methods = Hash.new(0)
        w.fetch("methods").each do |_, name, _, ir, _|
          methods[name.delete_prefix("Arel::Collectors::")] += ir if name.include?("Arel::Collectors::")
        end
        rows[[run.fetch("app"), w.fetch("workload")]] = [w.fetch("ir_per_op"), methods]
      end
    end
    rows.values.flat_map { _2.keys }.uniq.sort.each do |method|
      puts [method, rows.values.sum { |total, costs| 100.0 * costs[method] / total } / rows.size].join("\t")
    end
    rows
  end
  twins.first.each do |key, (total, costs)|
    b = twins.last[key]&.first
    puts [*key, total, b, b && 100 * (b - total) / total, costs.values.sum, costs["Composite#<<"]].join("\t")
  end
end
