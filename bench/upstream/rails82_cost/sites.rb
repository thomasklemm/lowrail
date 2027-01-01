# frozen_string_literal: true

# ruby sites.rb OUT [MIN]  Rises that a request's total hides: objects per operation by allocating file and class, main
# against 8.1.4.1, from the alloc-interp runs. Files in which a class rose by MIN or more in some operation.
require "json"
out, min = ARGV
rows = Hash.new { |h, k| h[k] = [] }
Dir["#{out}/*/am/*-interpreter.json"].each do |f|
  app = File.basename(File.dirname(f, 2))
  new, old = [f, f.sub("/am/", "/aold/")].map { |p| JSON.parse(File.read(p))["workloads"].to_h { [_1["workload"], _1["sites"]] } }
  new.each do |op, sites|
    sums = [old.fetch(op), sites].map { |s| s.group_by { _1["file"].sub(/-\d[\w.-]*\//, "/") }.transform_values { |v| v.sum { _1["objects_per_op"] } } }
    (sums[0].keys | sums[1].keys).each { |k| d = (sums[1][k] || 0) - (sums[0][k] || 0); rows[k] << [d, "#{app} #{op}"] if d >= (min || 15).to_f }
  end
end
rows.sort_by { -_2.sum(&:first) }.each { |k, v| puts [v.size, v.map(&:first).sort[v.size / 2].round(1), *v.max.then { [_1[0].round(1), _1[1]] }, k].join("\t") }
