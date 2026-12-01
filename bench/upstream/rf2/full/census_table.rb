# frozen_string_literal: true

# Census instructions per op: main against L, H2 and U, each the mean of its label and A/A twin (LABEL2), for one
# logging level, plus a summary (mean, range, workloads beyond the A/A). A change counts as beyond the A/A when
# |Δ| exceeds both A/As of its pair (main's and the shape's) and no run of the four had a GC.
#   ruby census_table.rb DIR gen|fat
require "json"
dir, level = ARGV.fetch(0), ARGV.fetch(1)
shapes = %w[L H2 U].select { File.directory?(File.join(dir, "#{_1}-#{level}2")) }
apps = %w[blog redprints-cfp react-starter-kit]
load = lambda do |label|
  apps.to_h do |app|
    path = File.join(dir, label, "#{app}-interpreter.json")
    [app, File.exist?(path) ? JSON.parse(File.read(path))["workloads"].to_h { [_1["workload"], _1] } : {}]
  end
end
data = (["main"] + shapes).to_h { |t| [t, [load.("#{t}-#{level}"), load.("#{t}-#{level}2")]] }
num = ->(x) { x.round.to_s.reverse.scan(/\d{1,3}/).join(",").reverse }
pc = ->(x) { format("%+.2f%%", x * 100) }
rows = []
apps.each do |app|
  data["main"][0][app].each_key do |w|
    v = data.transform_values { |(a, b)| [a[app][w], b[app][w]] }
    next unless v.values.flatten.all?
    m = (v["main"][0]["ir_per_op"] + v["main"][1]["ir_per_op"]) / 2.0
    r = { app:, w:, main: m, aa: {}, d: {}, obj: {}, gc: v.values.flatten.sum { _1["gc_runs"] } }
    v.each do |t, (a, b)|
      r[:aa][t] = (b["ir_per_op"] - a["ir_per_op"]) / m
      r[:d][t] = ((a["ir_per_op"] + b["ir_per_op"]) / 2.0 - m) / m unless t == "main"
      r[:obj][t] = (a["objects_per_op"] + b["objects_per_op"]) / 2.0
    end
    rows << r
  end
end
beyond = ->(r, s) { r[:gc].zero? && r[:d][s].abs > [r[:aa]["main"].abs, r[:aa][s].abs].max }
title = level == "gen" ? "logging as generated" : "census default :fatal"
puts "Census, #{title}: Ruby 4.0.10, interpreter, census-14 heap, Rails main eeab6b0037 against #{shapes.join(", ")}"
puts "(instructions per op; Δ against main; **bold** when beyond both A/As)"
puts
puts "| App | Workload | main Ir/op | #{shapes.map { "#{_1} Δ" }.join(" | ")} | A/A main | #{shapes.map { "A/A #{_1}" }.join(" | ")} | objects main / #{shapes.join(" / ")} | GC runs |"
puts "| --- | --- | ---: |#{" ---: |" * shapes.size} ---: |#{" ---: |" * shapes.size} --- | ---: |"
rows.each do |r|
  ds = shapes.map { |s| beyond.(r, s) ? "**#{pc.(r[:d][s])}**" : pc.(r[:d][s]) }
  puts "| #{r[:app]} | #{r[:w]} | #{num.(r[:main])} | #{ds.join(" | ")} | #{pc.(r[:aa]["main"])} | #{shapes.map { pc.(r[:aa][_1]) }.join(" | ")} | " \
    "#{(["main"] + shapes).map { r[:obj][_1].round(1) }.join(" / ")} | #{r[:gc]} |"
end
puts
puts "| Shape | Workloads | Mean Δ | Median Δ | Range | Beyond A/A: lower / higher | Mean Δ objects | Median Δ objects |"
puts "| --- | ---: | ---: | ---: | --- | --- | ---: | ---: |"
shapes.each do |s|
  d = rows.map { _1[:d][s] }
  lo = rows.count { beyond.(_1, s) && _1[:d][s] < 0 }
  hi = rows.count { beyond.(_1, s) && _1[:d][s] > 0 }
  o = rows.map { _1[:obj][s] - _1[:obj]["main"] }.sort
  dobj = o.sum / o.size
  puts "| #{s} | #{rows.size} | #{pc.(d.sum / d.size)} | #{pc.(d.sort[d.size / 2 - 1, 2].sum / 2)} | #{pc.(d.min)} to #{pc.(d.max)} | #{lo} / #{hi} | #{format("%+.1f", dobj)} | #{format("%+.1f", o[o.size / 2 - 1, 2].sum / 2)} |"
end
