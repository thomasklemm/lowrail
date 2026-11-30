# Per-workload Ir/op and objects/op for the CKS1 blog cpu-census labels: A/A (cks1-cb vs cks1-cb2) and head (cks1-ch vs cks1-cb),
# plus the self Ir of Hash#symbolize_keys! frames per op where the sampler recorded them.
require "json"
dir = ARGV[0] || ".lowrail/private/cpu-census"
labs = %w[cks1-cb cks1-cb2 cks1-ch]
%w[interpreter yjit].each do |m|
  d = labs.map { |l| JSON.parse(File.read(File.join(dir, l, "blog-#{m}.json")))["workloads"].to_h { [_1["workload"], _1] } }
  puts "== #{m}"
  puts format("%-42s %12s %8s %8s %6s %6s %6s", "workload", "base Ir/op", "A/A %", "head %", "flat", "objΔaa", "objΔ")
  d[0].each_key do |w|
    a, a2, h = d.map { _1[w] }
    pct = ->(x, y) { (y["ir_per_op"] - x["ir_per_op"]) * 100.0 / x["ir_per_op"] }
    flat = [a, a2, h].map { _1["jit_flat"].nil? ? "-" : (_1["jit_flat"] ? "y" : "n") }.join
    puts format("%-42s %12d %+8.2f %+8.2f %6s %+6.1f %+6.1f", w[0, 42], a["ir_per_op"], pct.(a, a2), pct.(a, h), flat,
      a2["objects_per_op"] - a["objects_per_op"], h["objects_per_op"] - a["objects_per_op"])
  end
end
