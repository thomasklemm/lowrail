# For a --wall cell that failed the JIT-flat gate: which processes moved, and the same estimator over only the rounds
# whose three processes were all JIT-flat for that case (a record-only diagnostic, not a claim).
#   ruby flat_rounds.rb wall/blog-zjit/results.json
require "json"
def median(xs) = (s = xs.sort; n = s.size; n.odd? ? s[n / 2] : (s[n / 2 - 1] + s[n / 2]) / 2.0)
def boot(rounds)
  rng = Random.new(1)
  m = Array.new(5000) { median(Array.new(rounds.size) { rounds[rng.rand(rounds.size)] }.flatten) }.sort
  [m[124], m[4875]]
end
pct = ->(x) { format("%+.1f%%", (Math.exp(x) - 1) * 100) }
JSON.parse(File.read(ARGV.fetch(0)))["wall"].each do |name, c|
  moved = c.dig("jit", "windows").reject { |w| w["counters"].values.all? { |b, a| b && b == a } }.map { _1["window"] }
  bad = moved.map { _1[/\Ar(\d+)/, 1].to_i }.uniq
  est = c["rounds"].each_with_index.reject { |_, i| bad.include?(i + 1) }.map do |r, _|
    r.transform_values { |w| q = w["cpu"].sort; Math.log(q[((q.size - 1) * 0.1).round]) }
  end
  next puts("#{name}: #{moved.size} of #{c["rounds"].size * 3} processes moved; no all-flat round") if est.empty?
  ch = est.map { [_1["candidate"] - _1["base"], _1["candidate"] - _1["base2"]] }
  aa = est.map { [_1["base2"] - _1["base"]] }
  puts "#{name}: #{moved.size} of #{c["rounds"].size * 3} processes moved (#{moved.first(6).join(", ")}#{", …" if moved.size > 6}); " \
    "#{est.size} all-flat rounds: change #{pct.(median(ch.flatten))} [#{boot(ch).map(&pct).join(", ")}], " \
    "A/A #{pct.(median(aa.flatten))} [#{boot(aa).map(&pct).join(", ")}]"
end
