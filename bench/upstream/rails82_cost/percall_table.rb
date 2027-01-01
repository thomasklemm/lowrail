# frozen_string_literal: true

# ruby percall_table.rb DIR OLD NEW MODE [LIMIT]  Change of instructions and objects per call, mean of two runs a side.
# A change counts when it exceeds the larger spread within a side and the ranges don't overlap; JIT rows only if flat.
require "json"
dir, old, new, mode, limit = ARGV
runs = [old, new].flat_map { |l| [1, 2].map { |i| Dir["#{dir}/#{l}-#{mode}-#{i}{,.*}.json"].flat_map { |f| JSON.parse(File.read(f))["cases"] }.to_h { [_1["case"], _1] } } }
rows = runs[0].keys.filter_map do |c|
  r = runs.map { _1[c] }
  next if r.any? { _1.nil? || _1["error"] }
  a, b, x, y = r.map { _1["ir"] }
  flat = r.all? { _1["flat"] }
  base = (a + b) / 2
  change, aa = 50 * (x + y - a - b) / base, 100 * [(a - b).abs, (x - y).abs].max / base
  apart = [x, y].min > [a, b].max || [x, y].max < [a, b].min
  [c, base, (x + y) / 2, change, aa, flat && apart && change.abs > aa, flat, (r[0]["objects"] + r[1]["objects"]) / 2, (r[2]["objects"] + r[3]["objects"]) / 2]
end.sort_by { -_1[3] }
warn "#{mode}: #{rows.size} cases, #{rows.count { _1[6] }} flat; outside A/A #{rows.count { _1[5] && _1[3] > 1 }} up >1%, #{rows.count { _1[5] && _1[3] < -1 }} down >1%; median #{rows.map { _1[3] }.sort[rows.size / 2].round(2)}%"
puts "change%\tA/A\told\tnew\tobj old\tobj new\tcase"
rows.first((limit || rows.size).to_i).each { |c, a, b, d, aa, ok, flat, oa, ob| puts format("%+.2f%s\t%.2f\t%d\t%d\t%.1f\t%.1f\t%s%s", d, ok ? "" : "?", aa, a, b, oa, ob, c, flat ? "" : " (not flat)") }
