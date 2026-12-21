# frozen_string_literal: true

require "json"

def median(values)
  sorted = values.sort
  (sorted[(values.size - 1) / 2] + sorted[values.size / 2]) / 2.0
end

root = ARGV.fetch(0)
prices = JSON.load_file("#{root}/price/results.json")
puts "mode page replay_Ir replay_AA_Ir saved_objects request_Ir request_AA_% real_lines_Ir replay_% wall_ms (min,median,max per twin)"
prices.fetch("instructions").each do |key, cell|
  mode, page = key.split
  raise key unless cell.fetch("claim")
  saving = cell.fetch("base") - cell.fetch("candidate")
  objects = prices.fetch("objects").fetch(key)
  puts [key, saving.round, (cell["base1"] - cell["base2"]).abs.round, objects["base"] - objects["candidate"]].join(" ")
  mode = "interpreter" if mode == "interp"
  twins = %w[aa aa2].map do |label|
    JSON.load_file("#{root}/#{label}/casa-#{mode}.json").fetch("workloads").find { _1["workload"].tr(" ", "_") == page }
  end
  if twins.all? { _1.fetch("jit_flat") && _1.fetch("gc_runs").zero? }
    totals = twins.map { _1.fetch("ir_per_op") }
    lines = twins.map do |w|
      w.fetch("sites").select { _1["file"].end_with?("/visitors/visitor.rb") && [35, 37].include?(_1["line"]) }.sum { _1["ir_per_op"] }
    end
    total = median(totals)
    puts [total.round, (100 * (totals.first - totals.last).abs / total).round(3), median(lines).round, (100 * saving / total).round(3)].join(" ")
  else
    puts "request Ir rejected"
  end
  1.upto(2) do |i|
    run = JSON.load_file("#{root}/wall/#{mode}#{i}.json")
    samples = run.fetch("samples").select { !_1["warm"] && _1["workload"].tr(" ", "_") == page }
    raise unless samples.size == 30
    ms = samples.map { _1.fetch("ns") / run.fetch("calls") / 1e6 }
    moved = samples.count { _1["before"] != _1["after"] }
    p [ms.min, median(ms), ms.max, moved]
  end
end

Dir["#{root}/*-*/results.json"].sort.each do |file|
  JSON.load_file(file).fetch("wall").each do |page, c|
    p [File.basename(File.dirname(file)), page, c.fetch("claim"), (c["base"] - c["candidate"]) * 1e6,
      c["aa_ci"], c["change_ci"]]
  end
end
