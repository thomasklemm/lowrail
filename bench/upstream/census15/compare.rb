# frozen_string_literal: true

# ruby compare.rb ROOT MODE OLD OLD2 MAIN MAIN2
require "json"

def median(xs)
  sorted = xs.sort
  (sorted[(xs.size - 1) / 2] + sorted[xs.size / 2]) / 2.0
end

def compare(key, rows)
  a, b, x, y = rows.map do |row|
    value = row.fetch(key)
    Array === value ? median(value) : value
  end
  scale = key == "ir_per_op" ? 200.0 / (a + b) : 1.0
  change = (x + y - a - b) / 2.0 * scale
  aa = [(a - b).abs, (x - y).abs].max * scale
  signal = change.abs > aa && ([x, y].min > [a, b].max || [x, y].max < [a, b].min)
  [change, aa, signal]
end

root, mode, *labels = ARGV
abort "supply both pairs" unless labels.size == 4
rubies = []
runs = labels.map do |label|
  data = {}
  Dir["#{root}/#{label}/*-#{mode}.json"].sort.each do |file|
    run = JSON.parse(File.read(file))
    rubies << run.fetch("ruby")
    abort "wrong mode: #{file}" unless run.fetch("mode") == mode
    run.fetch("workloads").each do |row|
      key = [run.fetch("app"), row.fetch("kind"), row.fetch("workload")]
      raise "duplicate #{key}" if data.key?(key)
      data[key] = row
    end
  end
  data
end
keys = runs.first.keys
abort "no matched workloads" if keys.empty?
abort "unmatched workloads" unless runs.all? { _1.keys.sort == keys.sort }
abort "different Ruby pins" unless rubies.uniq.one?
metric = runs.first.values.first.key?("ir_per_op") ? "ir_per_op" : "gc_enabled_objects_per_op"
rows = keys.filter_map do |key|
  ws = runs.map { _1.fetch(key) }
  next if metric == "ir_per_op" && !ws.all? { _1.fetch("jit_flat") }
  [*key, *compare(metric, ws)]
end
warn "#{mode} #{metric}: #{keys.size} matched, #{keys.size - rows.size} nonflat"
puts "app\tkind\tworkload\tdelta\tmax_aa\toutside"
rows.sort_by { -_1[3] }.each do |app, kind, name, change, aa, signal|
  puts [app, kind, name, "%.3f" % change, "%.3f" % aa, signal].join("\t")
end
rows.group_by(&:first).merge("ALL" => rows).each do |app, group|
  next if group.empty?
  delta = group.map { _1[3] }
  signals = group.select(&:last).map { _1[3] }
  warn "%18s %2d median %+.3f range %+.3f..%+.3f; beyond ±1 outside A/A: %d down, %d up" %
    [app, group.size, median(delta), delta.min, delta.max, signals.count { _1 < -1 }, signals.count { _1 > 1 }]
end
