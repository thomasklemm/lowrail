# Summarizes rounds.sh and method.sh output.
#   ruby summary.rb RUBY_BENCH_DIR OUT_DIR
# Rule of docs/upstream/body-numbers.md (--wall): the change is the median over rounds of head/master and head/aa,
# the A/A is the median of aa/master; seeded 95% percentile-bootstrap intervals resample whole rounds. A change
# counts only when the A/A interval contains 0 and the change interval doesn't.
require "json"
rb, dir = ARGV.map { File.expand_path(_1) }
ARMS = %w[master aa head]

def median(xs) = (s = xs.sort; n = s.size; n.odd? ? s[n / 2] : (s[n / 2 - 1] + s[n / 2]) / 2.0)
def ci(rounds, rng = Random.new(41231))
  stats = Array.new(5000) { yield Array.new(rounds.size) { rounds[rng.rand(rounds.size)] } }.sort
  [stats[125], stats[4874]]
end
def show(label, unit, rounds)
  aa = ->(rs) { median(rs.map { (_1["aa"] / _1["master"] - 1) * 100 }) }
  ch = ->(rs) { median(rs.flat_map { |r| %w[master aa].map { (r["head"] / r[_1] - 1) * 100 } }) }
  a, c = ci(rounds, &aa), ci(rounds, &ch)
  verdict = if !(a[0] <= 0 && a[1] >= 0) then "no claim: A/A excludes 0"
            elsif c[0] <= 0 && c[1] >= 0 then "within noise"
            else "outside noise" end
  below = rounds.count { |r| r["head"] < r["master"] && r["head"] < r["aa"] }
  single = rounds.map { (_1["aa"] / _1["master"] - 1) * 100 }
  puts format("%-32s master %9.1f  aa %9.1f  head %9.1f %s | A/A %+.1f%% [%+.1f, %+.1f] | head %+.1f%% [%+.1f, %+.1f] | head below both %d/%d | single-round A/A %+.1f…%+.1f%% | %s",
              label, *ARMS.map { |arm| median(rounds.map { _1[arm] }) }, unit, aa.(rounds), *a, ch.(rounds), *c,
              below, rounds.size, *single.minmax, verdict)
end

files = Dir["#{dir}/r*.json"].sort_by { _1[/r(\d+)\.json/, 1].to_i }
raw = files.map { JSON.parse(File.read(_1)).fetch("raw_data") }
puts "ruby-bench, #{raw.size} rounds (medians over rounds; time/itr is each process's mean timed iteration)"
%w[lobsters shipit railsbench].each do |bench|
  pick = ->(&f) { raw.map { |r| ARMS.to_h { |arm| [arm, f.(r.fetch(arm).fetch(bench)).to_f] } } }
  show("#{bench} compile_time", "ms", pick.() { _1["zjit_stats"]["compile_time_ns"] / 1e6 })
  show("#{bench} compile_lir_time", "ms", pick.() { _1["zjit_stats"]["compile_lir_time_ns"] / 1e6 })
  show("#{bench} time/itr", "ms", pick.() { |b| b["bench"].sum / b["bench"].size * 1000 })
  show("#{bench} 1st itr", "ms", pick.() { |b| (b["warmup"] + b["bench"]).first * 1000 })
  ARMS.each do |arm|
    z = raw.map { _1[arm][bench]["zjit_stats"] }
    n = raw.map { [_1[arm][bench]["warmup"].size, _1[arm][bench]["bench"].size] }.uniq
    puts "  #{arm}: warmup/timed iterations #{n.inspect}, " + %w[compiled_iseq_count failed_iseq_count code_region_bytes].map { |k| "#{k} #{z.map { |s| s[k] }.minmax.uniq.join("…")}" }.join(", ")
  end
end

if File.exist?("#{dir}/method.txt")
  rows = File.readlines("#{dir}/method.txt").map { |l| l.scan(/(\w+)=(\S+)/).to_h }
  rows.group_by { _1["n"] }.each do |n, rs|
    by_round = rs.group_by { _1["round"] }.values.map { |r| r.to_h { [_1["arm"], _1] } }
    puts "\nmethod with #{n} calls, #{by_round.size} rounds"
    { "compile_time_ns" => "compile_time", "compile_lir_time_ns" => "compile_lir_time",
      "first_3_calls_ns" => "first 3 calls", "warm_call_ns" => "warm call" }.each do |k, label|
      scale, unit = k == "warm_call_ns" ? [1e3, "us"] : [1e6, "ms"]
      show(label, unit, by_round.map { |r| ARMS.to_h { |arm| [arm, r[arm][k].to_f / scale] } })
    end
    puts "  iseqs/failed/code bytes: " + ARMS.map { |arm| "#{arm} #{by_round.map { |r| r[arm].values_at("compiled_iseq_count", "failed_iseq_count", "code_region_bytes").join("/") }.uniq.join(" ")}" }.join(", ")
  end
end

# ruby-bench's own table over all rounds: iterations of every round together, ZJIT stats the median over rounds.
require File.join(rb, "lib/results_table_builder")
require File.join(rb, "lib/table_formatter")
stats = %w[compile_time_ns compile_lir_time_ns]
data = ARMS.to_h do |arm|
  [arm, %w[lobsters railsbench shipit].to_h do |bench|
    rs = raw.map { _1[arm][bench] }
    [bench, { "warmup" => rs.flat_map { _1["warmup"] }, "bench" => rs.flat_map { _1["bench"] }, "rss" => median(rs.map { _1["rss"] }),
              "zjit_stats" => stats.to_h { |s| [s, median(rs.map { _1["zjit_stats"][s] }).round] } }]
  end]
end
table, format = Dir.chdir(rb) { ResultsTableBuilder.new(executable_names: ARMS, bench_data: data, zjit_stats: stats, include_pvalue: true).build }
puts "\nruby-bench table over all rounds (reconstructed with its ResultsTableBuilder; 1st itr columns come from round 1 only)"
puts TableFormatter.new(table, format, {}).to_s
