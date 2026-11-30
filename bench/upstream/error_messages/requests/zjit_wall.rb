# frozen_string_literal: true

# Summarizes zjit_wall_lane.sh: per process the 10th-percentile window (ms per window of CENSUS_WALL_CYCLES requests,
# GC on), per round the ratios branch/base and branch/base2 and the A/A base2/base; medians with seeded 95%
# percentile-bootstrap intervals over whole rounds. Only processes whose JIT-flat gate passed count.
#   ruby zjit_wall.rb OUT
require "json"

def p10(xs) = xs.sort[(xs.size * 0.1).floor]
def median(xs) = xs.sort.then { |s| s.size.odd? ? s[s.size / 2] : (s[s.size / 2 - 1] + s[s.size / 2]) / 2.0 }
def boot(rounds, rng)
  Array.new(2000) { yield Array.new(rounds.size) { rounds[rng.rand(rounds.size)] } }.sort.then { [_1[50], _1[1949]] }
end

ARGV.fetch(0).then { |out| Dir[File.join(out, "*/")].sort }.each do |dir|
  app = File.basename(dir)
  proc_value = {}
  Dir[File.join(dir, "r*-*.json")].each do |f|
    d = JSON.parse(File.read(f))
    next unless d["gate"] == "pass"
    proc_value[File.basename(f, ".json")] = p10(d["windows"].map { _1["ms"] }) / d["ops"]
  end
  rounds = proc_value.keys.map { _1[/\Ar\d+/] }.uniq.sort.filter_map do |r|
    b, b2, c = %w[base base2 branch].map { proc_value["#{r}-#{_1}"] }
    [c / b, c / b2, b2 / b, b, c] if b && b2 && c
  end
  next puts("#{app}: no complete round yet") if rounds.empty?
  rng = Random.new(42)
  change = ->(rs) { median(rs.flat_map { _1[0, 2] }) - 1 }
  aa = ->(rs) { median(rs.map { _1[2] }) - 1 }
  ci = ->(f) { boot(rounds, rng) { f.(_1) }.map { format("%+.1f%%", 100 * _1) }.join(", ") }
  puts format("%-18s rounds %2d  base %.3f ms/req  branch %.3f ms/req  change %+.1f%% [%s]  A/A %+.1f%% [%s]", app, rounds.size,
    median(rounds.map { _1[3] }), median(rounds.map { _1[4] }), 100 * change.(rounds), ci.(change), 100 * aa.(rounds), ci.(aa))
end
