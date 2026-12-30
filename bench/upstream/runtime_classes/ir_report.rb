# frozen_string_literal: true

# ir_report.rb OUT: instructions and objects per operation, patched against base, from script/cpu-census runs with the
# labels base, patched, base2, patched2. A/A is the larger spread within a side in percent of the base mean.
require "json"
Dir[File.join(ARGV.fetch(0), "base", "*-*.json")].sort.each do |file|
  runs = %w[base base2 patched patched2].map do |label|
    path = file.sub("/base/", "/#{label}/")
    next unless File.exist?(path)
    JSON.parse(File.read(path))["workloads"].to_h { [_1["workload"], _1] }
  end
  next if runs.any?(&:nil?)
  runs.first.each_key do |name|
    b1, b2, p1, p2 = runs.map { _1.fetch(name) }
    line = %w[ir_per_op objects_per_op].map do |key|
      b, p = [b1, b2].map { |w| w[key] }, [p1, p2].map { |w| w[key] }
      mean = b.sum / 2.0
      aa = [b, p].map { (_1.max - _1.min) / mean * 100 }.max
      format("%.0f -> %.0f  %+.2f%% (A/A %.2f)", mean, p.sum / 2.0, (p.sum / b.sum.to_f - 1) * 100, aa)
    end
    flat = [b1, b2, p1, p2].all? { _1["jit_flat"] }
    puts [File.basename(file, ".json"), name, "Ir #{line[0]}", "objects #{line[1]}", ("not flat" unless flat)].compact.join("\t")
  end
end
