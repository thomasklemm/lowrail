# frozen_string_literal: true

# Census workloads with logging as generated (lgen, lgen2) against :fatal (lfat, lfat2): instructions and objects per
# request, their A/A, the difference, and the difference split into logging categories by method self cost
# (floor_table.rb's rules, applied to each sampled method's own label).
#   ruby census_logging_table.rb DIR
require "json"
eval(File.read(File.join(__dir__, "floor_table.rb")).split("\ndir = ARGV").first)

dir = ARGV.fetch(0)
load_label = lambda do |label|
  Dir["#{dir}/#{label}/*-interpreter.json"].flat_map do |path|
    run = JSON.parse(File.read(path))
    run["workloads"].map do |w|
      cats = Hash.new(0.0)
      w["methods"].each { |m| cats[category(m["method"], m["file"]) || "other (Ruby core, gems)"] += m["self_ir_per_op"] }
      [[run["app"], w["workload"]], { ir: w["ir_per_op"], objects: w["objects_per_op"], gc: w["gc_runs"], cats: cats }]
    end
  end.to_h
end
gen, gen2, fat, fat2 = %w[lgen lgen2 lfat lfat2].map { load_label.(_1) }
rows = gen.keys.select { fat.key?(_1) && gen2.key?(_1) && fat2.key?(_1) }.map do |key|
  g = (gen[key][:ir] + gen2[key][:ir]) / 2
  f = (fat[key][:ir] + fat2[key][:ir]) / 2
  aa_g = (gen[key][:ir] - gen2[key][:ir]).abs / g
  aa_f = (fat[key][:ir] - fat2[key][:ir]).abs / f
  go = (gen[key][:objects] + gen2[key][:objects]) / 2
  fo = (fat[key][:objects] + fat2[key][:objects]) / 2
  cats = (gen[key][:cats].keys | fat[key][:cats].keys).to_h do |c|
    [c, (gen[key][:cats][c] + gen2[key][:cats][c] - fat[key][:cats][c] - fat2[key][:cats][c]) / 2.0]
  end
  { app: key[0], workload: key[1], gen: g, fat: f, delta: (g - f) / g, aa: [aa_g, aa_f].max, dobj: go - fo, gobj: go,
    gc: [gen, gen2, fat, fat2].sum { _1[key][:gc] }, cats: cats, gen_cats: gen[key][:cats], g1: gen[key][:ir] }
end
counted = rows.select { _1[:delta].abs > _1[:aa] && _1[:gc].zero? }
puts "# Census workloads, logging as generated against :fatal (Ruby 4.0.10, interpreter, Rails main 8b77cc819b)"
puts
puts "| App | Workload | Generated Ir | :fatal Ir | Δ % of generated | A/A (max of both) | Δ objects | GC runs |"
puts "| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |"
rows.sort_by { [_1[:app], -_1[:delta]] }.each do |r|
  printf("| %s | %s | %d | %d | %.2f%% | %.2f%% | %.1f | %d |\n", r[:app], r[:workload], r[:gen], r[:fat], 100 * r[:delta], 100 * r[:aa], r[:dobj], r[:gc])
end
sorted = rows.map { _1[:delta] }.sort
median = sorted[sorted.size / 2]
puts
printf("%d workloads; Δ mean %.2f%%, median %.2f%%, max %.2f%% (%s); %d beyond their A/A with no GC in any window; objects Δ mean %.1f of %.1f\n",
  rows.size, 100 * rows.sum { _1[:delta] } / rows.size, 100 * median, 100 * rows.map { _1[:delta] }.max,
  rows.max_by { _1[:delta] }.values_at(:app, :workload).join(" "), counted.size, rows.sum { _1[:dobj] } / rows.size, rows.sum { _1[:gobj] } / rows.size)
puts
puts "## Where the difference goes (method self Ir, generated − :fatal, as % of the generated request; mean over workloads)"
puts
puts "| Category | Mean | Max |"
puts "| --- | ---: | ---: |"
cats = rows.flat_map { _1[:cats].keys }.uniq
cats.map { |c| [c, rows.sum { _1[:cats].fetch(c, 0) / _1[:gen] } / rows.size, rows.map { _1[:cats].fetch(c, 0) / _1[:gen] }.max] }
  .sort_by { -_2 }.each { |c, mean, max| printf("| %s | %.2f%% | %.2f%% |\n", c, 100 * mean, 100 * max) if mean.abs >= 0.0005 }
