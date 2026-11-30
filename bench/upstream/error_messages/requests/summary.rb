# frozen_string_literal: true

# Ir per invalid-form request, main (BASE, A/A BASE2) against the branch (CANDIDATE), from script/cpu-census runs
# (.lowrail/private/cpu-census, archived beside this file): em1m em1m2 em1b on Ruby 4.0.10, em1zcm em1zcm2 em1zcb
# under ZJIT on Ruby master 0d399335b7.
#   ruby summary.rb CPU_CENSUS_OUT [BASE BASE2 CANDIDATE]
require "json"
out = ARGV.fetch(0)
labels = ARGV[1, 3].then { _1.size == 3 ? _1 : %w[em1m em1m2 em1b] }
puts "| app | workload | mode | main Ir/op | A/A | branch Ir/op | change | JIT-flat (m, m2, b) |"
puts "| --- | --- | --- | ---: | ---: | ---: | ---: | --- |"
Dir[File.join(out, labels[0], "*.json")].reject { _1.end_with?("meta.json") }.sort.each do |f|
  name = File.basename(f)
  m, m2, b = labels.map { JSON.parse(File.read(File.join(out, _1, name)))["workloads"][0] }
  mean = (m["ir_per_op"] + m2["ir_per_op"]) / 2
  mode = name[/-(\w+)\.json\z/, 1]
  flat = [m, m2, b].map { _1["jit_flat"].nil? ? "-" : _1["jit_flat"] }.join(" ")
  puts format("| %s | %s | %s | %.0f | %+.2f%% | %.0f | %+.2f%% | %s |", name.sub(/-\w+\.json\z/, ""), m["workload"], mode,
    m["ir_per_op"], 100 * (m2["ir_per_op"] - m["ir_per_op"]) / mean, b["ir_per_op"], 100 * (b["ir_per_op"] / mean - 1), flat)
end
