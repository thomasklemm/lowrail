# Per-workload instructions per op: base lgen/lgen2 (main) and pm3gen/pm3gen2 (PM3), logging as generated.
#   ruby census_table.rb DIR
require "json"
dir = ARGV.fetch(0)
labels = %w[lgen lgen2 pm3gen pm3gen2]
apps = %w[blog redprints-cfp react-starter-kit]
rows = []
apps.each do |app|
  data = labels.to_h { |l| [l, JSON.parse(File.read(File.join(dir, l, "#{app}-interpreter.json")))["workloads"].to_h { [_1["workload"], _1] }] }
  data["lgen"].each_key do |w|
    v = labels.map { |l| data[l][w] }
    ir = v.map { _1["ir_per_op"] }
    obj = v.map { _1["objects_per_op"] }
    gc = v.map { _1["gc_runs"] }
    base = (ir[0] + ir[1]) / 2
    rows << [app, w, ir, obj, gc, (ir[1] - ir[0]) / base * 100, (ir[3] - ir[2]) / base * 100, ((ir[2] + ir[3]) / 2 - base) / base * 100]
  end
end
puts "| App | Workload | main Ir/op | PM3 Ir/op | Δ | A/A main | A/A PM3 | objects main → PM3 | GC runs |"
puts "| --- | --- | ---: | ---: | ---: | ---: | ---: | --- | --- |"
rows.each do |app, w, ir, obj, gc, aa_m, aa_p, d|
  printf "| %s | %s | %s | %s | %+.2f%% | %+.2f%% | %+.2f%% | %s | %s |\n", app, w, ((ir[0] + ir[1]) / 2).round.to_s.reverse.scan(/\d{1,3}/).join(",").reverse,
    ((ir[2] + ir[3]) / 2).round.to_s.reverse.scan(/\d{1,3}/).join(",").reverse, d, aa_m, aa_p, obj.map { _1.round(1) }.join(" / "), gc.join("/")
end
