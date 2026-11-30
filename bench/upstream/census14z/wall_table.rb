# frozen_string_literal: true

# Wall time per operation from lane.sh wall (docs/upstream/zjit-census-14.md); zjit_gap_bet/wall_table.rb's method
# with the interpreter as a third mode.
#   ruby wall_table.rb OUT [--json FILE]
# Per process: mean of its JIT-flat timed windows (the interpreter has no counters, so all its windows count). Per round:
# mode time = mean of twins a and b; ratios ZJIT/YJIT, ZJIT/interp, YJIT/interp; A/A = a / b per mode. Across rounds:
# geometric mean with a 95% bootstrap interval (10,000 resamples, seed 42).
require "json"

out = ARGV.fetch(0)
json_out = ARGV.include?("--json") ? ARGV[ARGV.index("--json") + 1] : nil

def process(path)
  j = JSON.parse(File.read(path))
  rows = j["windows"]
  flat = j["gate"] == "n/a" ? rows : rows.select { _1["flat"] }
  per = j["ops"].to_f
  { mean: flat.empty? ? nil : flat.sum { _1["ms"] } / flat.size / per, all: rows.sum { _1["ms"] } / rows.size / per,
    timed: rows.size, rejected: rows.size - flat.size, gate: j["gate"], ruby: j["ruby"] }
end

def geomean(xs) = Math.exp(xs.sum { Math.log(_1) } / xs.size)

def interval(xs)
  rng = Random.new(42)
  means = Array.new(10_000) { geomean(Array.new(xs.size) { xs[rng.rand(xs.size)] }) }.sort
  [geomean(xs), means[250], means[9749]]
end

def pct(x) = format("%+.1f%%", (x - 1) * 100)
def cell(iv) = "#{pct(iv[0])} [#{pct(iv[1])}, #{pct(iv[2])}]"

MODES = %w[interp yjit zjit].freeze
result = {}
Dir.children(out).sort.each do |app|
  dir = File.join(out, app)
  next unless File.directory?(dir)
  rounds = Dir.glob(File.join(dir, "r*-*.json")).group_by { File.basename(_1)[/\Ar\d+/] }
  rows = rounds.sort.filter_map do |round, files|
    p = files.to_h { [File.basename(_1, ".json").sub(/\Ar\d+-/, ""), process(_1)] }
    next unless MODES.product(%w[a b]).all? { p["#{_1}-#{_2}"]&.dig(:mean) }
    m = MODES.to_h { [_1, (p["#{_1}-a"][:mean] + p["#{_1}-b"][:mean]) / 2] }
    all = MODES.to_h { [_1, (p["#{_1}-a"][:all] + p["#{_1}-b"][:all]) / 2] }
    { round:, p:, m:, zy: m["zjit"] / m["yjit"], zi: m["zjit"] / m["interp"], yi: m["yjit"] / m["interp"],
      zy_all: all["zjit"] / all["yjit"], aa: MODES.to_h { [_1, p["#{_1}-a"][:mean] / p["#{_1}-b"][:mean]] } }
  end
  next if rows.empty?
  procs = rows.flat_map { |r| r[:p].to_a }
  rej = MODES.to_h { |mo| sel = procs.select { _1[0].start_with?(mo) }.map(&:last); [mo, [sel.sum { _1[:rejected] }, sel.sum { _1[:timed] }]] }
  result[app] = { rounds: rows.size, ms: MODES.to_h { |mo| [mo, geomean(rows.map { _1[:m][mo] })] },
    zjit_yjit: interval(rows.map { _1[:zy] }), zjit_interp: interval(rows.map { _1[:zi] }), yjit_interp: interval(rows.map { _1[:yi] }),
    zjit_yjit_all: geomean(rows.map { _1[:zy_all] }), aa: MODES.to_h { |mo| [mo, interval(rows.map { _1[:aa][mo] })] }, rejected: rej,
    per_round: rows.map { |r| { round: r[:round], ms: r[:p].transform_values { _1[:mean]&.round(4) }, zjit_yjit: r[:zy].round(4) } },
    rubies: procs.map { _1[1][:ruby] }.uniq }
end

puts "| app | rounds | interp ms/op | YJIT ms/op | ZJIT ms/op | **ZJIT/YJIT** [95%] | **ZJIT/interp** [95%] | YJIT/interp | A/A interp | A/A YJIT | A/A ZJIT | rejected windows (YJIT, ZJIT) |"
puts "| --- | ---: | ---: | ---: | ---: | --- | --- | --- | --- | --- | --- | --- |"
result.each do |app, r|
  puts "| #{app} | #{r[:rounds]} | #{MODES.map { format("%.3f", r[:ms][_1]) }.join(" | ")} | **#{cell(r[:zjit_yjit])}** | **#{cell(r[:zjit_interp])}** | " \
    "#{pct(r[:yjit_interp][0])} | #{MODES.map { cell(r[:aa][_1]) }.join(" | ")} | #{%w[yjit zjit].map { r[:rejected][_1].join("/") }.join(", ")} |"
end
# Apps where some mode has no flat window in some process (YJIT keeps compiling): all windows, ungated.
Dir.children(out).sort.each do |app|
  next if result.key?(app) || !File.directory?(File.join(out, app))
  rounds = Dir.glob(File.join(out, app, "r*-*.json")).group_by { File.basename(_1)[/\Ar\d+/] }
  rows = rounds.sort.filter_map do |_, files|
    p = files.to_h { [File.basename(_1, ".json").sub(/\Ar\d+-/, ""), process(_1)] }
    next unless MODES.product(%w[a b]).all? { p["#{_1}-#{_2}"] }
    m = MODES.to_h { [_1, (p["#{_1}-a"][:all] + p["#{_1}-b"][:all]) / 2] }
    { m:, zy: m["zjit"] / m["yjit"], zi: m["zjit"] / m["interp"], aa: MODES.to_h { [_1, p["#{_1}-a"][:all] / p["#{_1}-b"][:all]] },
      rej: %w[yjit zjit].to_h { |mo| [mo, %w[a b].sum { p["#{mo}-#{_1}"][:rejected] }] }, timed: p["yjit-a"][:timed] * 2 }
  end
  next if rows.empty?
  rej = %w[yjit zjit].map { |mo| "#{rows.sum { _1[:rej][mo] }}/#{rows.sum { _1[:timed] }}" }.join(", ")
  puts "| #{app} (ungated) | #{rows.size} | #{MODES.map { |mo| format("%.3f", geomean(rows.map { _1[:m][mo] })) }.join(" | ")} | " \
    "#{cell(interval(rows.map { _1[:zy] }))} | #{cell(interval(rows.map { _1[:zi] }))} | – | #{MODES.map { |mo| cell(interval(rows.map { _1[:aa][mo] })) }.join(" | ")} | #{rej} |"
end
puts
puts "Ungated rows average every timed window: their JIT kept compiling or invalidating in every window of some process."
puts "ZJIT/YJIT with rejected windows included: " + result.map { |a, r| "#{a} #{pct(r[:zjit_yjit_all])}" }.join(", ")
File.write(json_out, JSON.pretty_generate(result) + "\n") if json_out
