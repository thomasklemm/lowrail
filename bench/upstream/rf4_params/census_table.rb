# frozen_string_literal: true

# Per-workload census table for census_ir.sh's output: Ir and objects per operation for each label against rf4base,
# with rf4base2 (A/A, run right after rf4base) and rf4tail (base again after the candidates) as controls.
#   ruby census_table.rb OUT_DIR [APPS]
require "json"

dir = ARGV.fetch(0)
apps = (ARGV[1] || "blog,redprints-cfp,react-starter-kit").split(",")
labels = %w[rf4base2 rf4tail rf4memo rf4nopost]
load = ->(label, app) { JSON.parse(File.read(File.join(dir, label, "#{app}-interpreter.json")))["workloads"].to_h { [_1["workload"], _1] } rescue nil }
pct = ->(a, b) { a && b ? format("%+.2f%%", (a / b - 1) * 100) : "–" }
diff = ->(a, b) { a && b ? format("%+.1f", a - b) : "–" }
puts "| App | Workload | Base Ir/op | Objects/op | " + labels.map { "#{_1} Ir | #{_1} obj" }.join(" | ") + " |"
puts "| --- | --- | ---: | ---: | " + labels.map { "---: | ---:" }.join(" | ") + " |"
apps.each do |app|
  base = load.("rf4base", app) or next
  others = labels.to_h { [_1, load.(_1, app)] }
  base.each do |name, b|
    cells = labels.map do |l|
      o = others[l]&.[](name)
      "#{pct.(o&.[]("ir_per_op"), b["ir_per_op"])} | #{diff.(o&.[]("objects_per_op"), b["objects_per_op"])}"
    end
    puts "| #{app} | #{name} | #{b["ir_per_op"].round} | #{b["objects_per_op"].round(1)} | #{cells.join(" | ")} |"
  end
end
