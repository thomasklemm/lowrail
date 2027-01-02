# frozen_string_literal: true

# ruby wall_checks.rb OUT/wall: checks made after the result was known. They are not the claim (wall-rule.md is).
require "json"

root = ARGV.fetch(0)
APPS = %w[blog campfire casa fizzy hackatime lobsters mastodon pingcrm react-starter-kit redprints-cfp rubygems writebook].freeze
mean = ->(xs) { xs.sum / xs.size.to_f }
median = ->(xs) { s = xs.sort; (s[(s.size - 1) / 2] + s[s.size / 2]) / 2.0 }
pct = ->(l) { format("%+.1f%%", (Math.exp(l) - 1) * 100).sub("-", "−") }
runs = APPS.to_h { |a| [a, (1..16).map { |r| %w[w w2 o o2].to_h { |t| [t, JSON.parse(File.read(format("%s/%s/r%02d-%s/%s-yjit.json", root, a, r, t, a)))] } }] }
# 95% t interval over 8 blocks of two rounds, every app the same
interval = lambda do |apps, f|
  xs = (0...16).each_slice(2).map { |b| mean.(b.flat_map { |r| apps.map { |a| x = runs[a][r].transform_values(&f); Math.log((x["w"] + x["w2"]) / (x["o"] + x["o2"])) } }) }
  m = mean.(xs)
  h = 2.3646 * Math.sqrt(xs.sum { (_1 - m)**2 } / 7 / 8)
  "#{pct.(m)} [#{pct.(m - h)}, #{pct.(m + h)}]"
end
ms = ->(range) { ->(j) { mean.(j["windows"][range].map { _1["ms"] }) } }
puts "Rule: #{interval.(APPS, ms.(0..))}"
puts "Timed windows 1-10: #{interval.(APPS, ms.(0...10))}; 11-20: #{interval.(APPS, ms.(10..))}"
warm = ->(range) { ->(j) { mean.(j["warm_ms"][range]) } }
puts "Warm windows 11-20: #{interval.(APPS, warm.(10...20))}; 21-30: #{interval.(APPS, warm.(20..))}; 11-30 and all timed: " \
  "#{interval.(APPS, ->(j) { mean.(j["warm_ms"][10..] + j["windows"].map { _1["ms"] }) })}"
aa = ->(range, t) { runs.sum { |_, rs| rs.sum { |r| Math.log(mean.(r["#{t}2"]["warm_ms"][range]) / mean.(r[t]["warm_ms"][range])) } } / 192 }
puts "A/A of warm windows 21-30: with #{pct.(aa.(20.., "w"))}, without #{pct.(aa.(20.., "o"))}"
flat = ->(j) { j["windows"].select { _1["flat"] }.map { _1["ms"] } }
ok = APPS.select { |a| runs[a].all? { |r| r.values.all? { flat.(_1).size >= 3 } } }
puts "Only windows that compiled nothing, apps with at least 3 in every process (#{ok.join(", ")}): #{interval.(ok, ->(j) { mean.(flat.(j)) })}; all windows of the same apps #{interval.(ok, ms.(0..))}" if ok.any?
puts "Median window: #{interval.(APPS, ->(j) { median.(j["windows"].map { _1["ms"] }) })}"
puts "Without GC time: #{interval.(APPS, ->(j) { mean.(j["windows"].map { _1["ms"] - _1["gc_ms"] }) })}"
aa_lane = lambda do |apps, t|
  xs = (0...16).each_slice(2).map { |b| mean.(b.flat_map { |i| apps.map { |a| Math.log(ms.(0..).(runs[a][i]["#{t}2"]) / ms.(0..).(runs[a][i][t])) } }) }
  m = mean.(xs)
  h = 2.3646 * Math.sqrt(xs.sum { (_1 - m)**2 } / 7 / 8)
  "#{pct.(m)} [#{pct.(m - h)}, #{pct.(m + h)}]"
end
[%w[mastodon blog writebook], %w[casa hackatime react-starter-kit], %w[rubygems fizzy redprints-cfp], %w[lobsters campfire pingcrm]].each.with_index(1) do |apps, i|
  puts "Lane #{i}: #{interval.(apps, ms.(0..))}; A/A with #{aa_lane.(apps, "w")}, without #{aa_lane.(apps, "o")}"
end
APPS.each { |a| puts "Leaving out #{a}: #{interval.(APPS - [a], ms.(0..))}" }
%w[w o].each do |t|
  js = APPS.flat_map { |a| runs[a].flat_map { |r| [r[t], r["#{t}2"]] } }
  flat = js.sum { |j| j["windows"].count { _1["flat"] } }
  puts "#{t == "w" ? "With" : "Without"}: #{flat} of #{js.size * 20} timed windows compiled nothing; " \
    "last warm windows against timed #{pct.(mean.(js.map { |j| Math.log(mean.(j["windows"].map { _1["ms"] }) / mean.(j["warm_ms"].last(10))) }))}"
end
