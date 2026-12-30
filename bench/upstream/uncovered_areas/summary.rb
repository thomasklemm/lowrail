#!/usr/bin/env ruby
# frozen_string_literal: true

# summary.rb counts|wall FILE...: per workload, what the second arm saves (instructions or CPU time) and its A/A.
#   counts  A/A is the widest gap between repeats of one arm, in percent of the first arm
#   wall    A/A is the median difference between the two copies of the first arm; the interval is a bootstrap of the median
require "json"

med = ->(a) { s = a.sort; n = s.size; n.odd? ? s[n / 2] : (s[n / 2 - 1] + s[n / 2]) / 2.0 }
command, *files = ARGV
groups = Hash.new { |h, k| h[k] = [] }
files.each do |file|
  run = JSON.parse(File.read(file))
  run["workloads"].each do |w|
    names = w["samples"].keys
    row = { name: w["workload"], kind: w["kind"], arms: [names.first, names.last] }
    if command == "counts"
      a, b = w["samples"].values
      row[:base], row[:other] = [a, b].map { |s| med.(s.map { _1["ir"] }) }
      row[:aa] = [a, b].map { |s| s.map { _1["ir"] }.minmax.reduce(:-).abs }.max / row[:base] * 100
      row[:saves] = (row[:base] - row[:other]) / row[:base] * 100
      row[:objects] = [a, b].map { |s| med.(s.map { _1["objects"] }).round }
      row[:jit] = (a + b).sum { _1["jit"] }
      row[:text] = format("%8.2fM %7.0fk  A/A %5.2f%%", row[:base] / 1e6, (row[:base] - row[:other]) / 1e3, row[:aa])
    else
      a, a2, b = w["samples"].values.map { |s| s.map(&:first) }
      base = a.zip(a2).map { |x, y| (x + y) / 2 }
      diffs = base.zip(b).map { |x, y| (x - y) / x * 100 }
      random = Random.new(1)
      boot = Array.new(2000) { med.(Array.new(diffs.size) { diffs[random.rand(diffs.size)] }) }.sort
      row[:base] = med.(base)
      row[:saves] = med.(diffs)
      row[:aa] = med.(a.zip(a2).map { |x, y| (y - x) / x * 100 })
      row[:objects] = w["samples"].values.values_at(0, 2).map { |s| med.(s.map { _1[2] }).round }
      row[:jit] = w["samples"].values.sum { |s| s.sum { _1[3] } }
      row[:text] = format("%8.2f ms [%5.2f, %5.2f]  A/A %5.2f%%", row[:base] * 1000, boot[50], boot[1949], row[:aa])
    end
    groups[[run["app"], run["area"], run["mode"]]] << row
  end
end
groups.each do |(app, area, mode), rows|
  puts "#{app} #{area} #{mode}, #{rows.first[:arms].join(" to ")}"
  rows.each { puts format("  %-52s saves %6.2f%% %s  objects %d to %d  compiled %d", _1[:name], _1[:saves], _1[:text], *_1[:objects], _1[:jit]) }
  next if rows.one?
  requests, jobs = rows.partition { !%w[job mailer].include?(_1[:kind].to_s) }
  [["requests", requests], ["jobs and mailers", jobs]].each do |label, set|
    next if set.empty?
    puts format("  = %d %s: median saving %.2f%% (%.2f to %.2f), median A/A %.2f%%", set.size, label, med.(set.map { _1[:saves] }), *set.map { _1[:saves] }.minmax, med.(set.map { _1[:aa].abs }))
  end
end
