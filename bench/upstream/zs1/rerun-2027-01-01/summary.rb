# Summarizes rounds.sh (rN.json) and lockstep.rb (BENCH-N.json) output.
#   ruby summary.rb RUBY_BENCH_DIR OUT_DIR
# OUT_DIR/timing: rounds of all five benchmarks; their shipit ran on Rails 8.1.4.1, the others on Rails main 8217632cf8.
# OUT_DIR/timing-shipit: rounds of shipit alone on Rails main. OUT_DIR/lockstep: alternating iterations on Rails main;
# OUT_DIR/shipit-rails-8.1.4.1/lockstep: the same for shipit on Rails 8.1.4.1.
# Rule of docs/upstream/body-numbers.md (--wall): the change is the median over rounds of head/master and head/aa,
# the A/A is the median of aa/master; seeded 95% percentile-bootstrap intervals resample whole rounds. A change
# counts only when the A/A interval contains 0 and the change interval doesn't. Positive = slower.
# A round's value per build is the mean of its iterations, as in ruby-bench's own table.
require "json"
rb, dir = ARGV.map { File.expand_path(_1) }
ARMS = %w[master aa head]
BENCHES = %w[lobsters railsbench shipit attr-read symbol-block]

def median(xs) = (s = xs.sort; n = s.size; n.odd? ? s[n / 2] : (s[n / 2 - 1] + s[n / 2]) / 2.0)
def mean(xs) = xs.sum.fdiv(xs.size)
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
            else c[0] > 0 ? "SLOWER" : "FASTER" end
  puts format("%-36s master %8.1f  aa %8.1f  head %8.1f %s | A/A %+.2f%% [%+.2f, %+.2f] | head %+.2f%% [%+.2f, %+.2f] | %s",
              label, *ARMS.map { |arm| median(rounds.map { _1[arm] }) }, unit, aa.(rounds), *a, ch.(rounds), *c, verdict)
end

def rounds(dir) = Dir["#{dir}/r*.json"].sort_by { _1[/r(\d+)\.json/, 1].to_i }.map { JSON.parse(File.read(_1)).fetch("raw_data") }
all, shipit = rounds("#{dir}/timing"), rounds("#{dir}/timing-shipit")
RAW = BENCHES.to_h { |b| [b, (b == "shipit" ? shipit : all).map { |r| ARMS.to_h { |arm| [arm, r.fetch(arm).fetch(b)] } }] }
RAW["shipit, Rails 8.1.4.1"] = all.map { |r| ARMS.to_h { |arm| [arm, r.fetch(arm).fetch("shipit")] } }
puts "ruby-bench rounds (medians over rounds; time/itr is each process's mean timed iteration)"
RAW.each do |bench, rs|
  pick = ->(&f) { rs.map { |r| r.transform_values { f.(_1).to_f } } }
  show("#{bench} time/itr", "ms", pick.() { |b| mean(b["bench"]) * 1000 })
  show("#{bench} 1st itr", "ms", pick.() { |b| (b["warmup"] + b["bench"]).first * 1000 })
  show("#{bench} compile_time", "ms", pick.() { _1["zjit_stats"]["compile_time_ns"] / 1e6 })
  n = rs.flat_map(&:values).map { [_1["warmup"].size, _1["bench"].size] }.uniq.transpose.map { _1.minmax.uniq.join("-") }
  puts "  #{rs.size} rounds; warmup iterations #{n[0]}, timed iterations #{n[1]}; processes without maxrss: #{rs.flat_map(&:values).count { !_1["maxrss"] }}"
end

{ "Rails main 8217632cf8" => "#{dir}/lockstep", "Rails 8.1.4.1" => "#{dir}/shipit-rails-8.1.4.1/lockstep" }.each do |rails, lock|
  Dir["#{lock}/*.json"].map { JSON.parse(File.read(_1)) }.group_by { _1["bench"] }.sort.each do |bench, rounds|
    warm, total = rounds[0]["warm"], rounds[0]["rows"]["master"].size
    rounds.sort_by! { _1["round"] }
    puts "\nalternating iterations, #{bench}#{", #{rails}" unless bench == "symbol-block"}: #{rounds.size} rounds, #{total} iterations per process"
    { "iterations #{warm + 1}-#{total}" => warm...total, "iterations 16-25" => 15...25 }.each do |name, range|
      pick = ->(&f) { rounds.map { |r| ARMS.to_h { |arm| [arm, f.(r["rows"][arm][range]).to_f] } } }
      show("#{name} wall", "ms", pick.() { |rows| mean(rows.map { _1[0] }) * 1000 })
      show("#{name} CPU", "ms", pick.() { |rows| mean(rows.map { _1[1] }) * 1000 })
      show("#{name} CPU without GC", "ms", pick.() { |rows| mean(rows.map { _1[1] * 1000 - _1[3] / 1e6 }) })
      show("#{name} GC", "ms", pick.() { |rows| mean(rows.map { _1[3] }) / 1e6 })
    end
    show("iteration 1", "ms", rounds.map { |r| ARMS.to_h { |arm| [arm, r["rows"][arm][0][0] * 1000] } })
    show("iteration 1, compile", "ms", rounds.map { |r| ARMS.to_h { |arm| [arm, r["rows"][arm][0][4] / 1e6] } })
    show("first #{warm} iterations, compile", "ms", rounds.map { |r| ARMS.to_h { |arm| [arm, r["rows"][arm][0...warm].sum { _1[4] } / 1e6] } })
    show("first #{warm} iterations, total", "ms", rounds.map { |r| ARMS.to_h { |arm| [arm, r["rows"][arm][0...warm].sum { _1[0] } * 1000] } })
    %w[master aa].each do |base|
      r = rounds.map { |x| (mean(x["rows"]["head"][warm...total].map(&:first)) / mean(x["rows"][base][warm...total].map(&:first)) - 1) * 100 }
      puts format("  head against %-6s alone %+.2f%% [%+.2f, %+.2f], head faster in %d of %d rounds", base, median(r), *ci(r) { median(_1) }, r.count(&:negative?), r.size)
    end
  end
end

# ruby-bench's own table over all rounds: iterations of every round together.
require File.join(rb, "lib/results_table_builder")
require File.join(rb, "lib/table_formatter")
data = ARMS.to_h do |arm|
  [arm, BENCHES.to_h do |bench|
    rs = RAW[bench].map { _1[arm] }
    [bench, { "warmup" => rs.flat_map { _1["warmup"] }, "bench" => rs.flat_map { _1["bench"] }, "rss" => median(rs.map { _1["rss"] }) }]
  end]
end
table, format = Dir.chdir(rb) { ResultsTableBuilder.new(executable_names: ARMS, bench_data: data, include_pvalue: true).build }
puts "\nruby-bench table over all rounds (reconstructed with its ResultsTableBuilder; 1st itr columns come from round 1 only)"
puts TableFormatter.new(table, format, {}).to_s
