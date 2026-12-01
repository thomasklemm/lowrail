# frozen_string_literal: true

# Re-tabulates a puma_cohort.rb directory from raw/*.json as puma_cohort.rb does, and once more with each process's
# 10th-percentile window taken over its JIT-flat windows only (windows where the JIT compiled nothing), with the
# count of excluded windows. For a JIT cohort whose strict JIT-flat gate fails on a few late compiles.
#   ruby puma_table.rb DIR
require "json"

dir = ARGV.fetch(0)
recs = Dir[File.join(dir, "raw", "r*.json")].map { JSON.parse(File.read(_1)) }
opts = JSON.parse(File.read(File.join(dir, "options.json")))
requests = opts.fetch("requests")
variants = opts.fetch("variants").split(",")
base = variants.first
def p10(xs) = xs.sort[(xs.size - 1) / 10]
def median(xs) = (s = xs.sort; s.size.odd? ? s[s.size / 2] : (s[s.size / 2 - 1] + s[s.size / 2]) / 2.0)

lines = ["# #{File.basename(dir)}: p10 over JIT-flat windows only", "",
         "| Metric | Variant | Base | Change [95%] | A/A [95%] | Excluded windows |", "| --- | --- | ---: | --- | --- | ---: |"]
excluded = recs.sum { |r| r["windows"].count { (_1["jit_moved"] || 0) != 0 } }
total = recs.sum { _1["windows"].size }
value = lambda do |r, m|
  ws = r["windows"].select { (_1["jit_moved"] || 0).zero? }
  p10(ws.map { m == "wall" ? _1["wall"] : _1["cpu"] / requests })
end
by_round = recs.group_by { _1["round"] }.values.map { |rs| rs.to_h { [_1["label"], _1] } }
srand 20261130
boot = ->(rounds, f) { Array.new(2000) { f.(Array.new(rounds.size) { rounds.sample }) }.sort.then { [_1[50], _1[1949]] } }
%w[wall cpu].each do |m|
  v = by_round.map { |rs| rs.transform_values { value.(_1, m) } }
  aa_f = ->(rs) { median(rs.map { _1["#{base}#2"] / _1[base] - 1 }) }
  variants.drop(1).each do |c|
    ch_f = ->(rs) { median(rs.flat_map { [_1[c] / _1[base] - 1, _1[c] / _1["#{base}#2"] - 1] }) }
    ci, aci = boot.(v, ch_f), boot.(v, aa_f)
    lines << format("| %s | %s | %.1f µs | %+.2f%% [%+.2f, %+.2f] | %+.2f%% [%+.2f, %+.2f] | %d of %d |", m, c,
      median(v.map { _1[base] }) * 1e6, ch_f.(v) * 100, ci[0] * 100, ci[1] * 100, aa_f.(v) * 100, aci[0] * 100,
      aci[1] * 100, excluded, total)
  end
end
puts lines
