# frozen_string_literal: true

# ruby table.rb OUT PHASE [WITHOUT=o] [--tsv FILE]
# OUT/PHASE/APP/ARM/APP-MODE.json from arm.sh: w, w2 (Rails main) and WITHOUT, WITHOUT2 (reverted tree).
# Per app: the sum over its operations, without -> with. Overall: every app counts the same (geometric mean of the
# apps' ratios), the sum over all operations (round 4's figure), and the median operation.
# A/A: each tree's second run against its first, on the same scale.
require "json"

out, phase, arm = ARGV.reject { _1.start_with?("--") }
tsv = ARGV[ARGV.index("--tsv") + 1] if ARGV.include?("--tsv")
ARGV.delete(tsv)
arm = "o" if arm.nil? || arm == tsv
labels = ["w", "w2", arm, "#{arm}2"]
APPS = %w[blog campfire casa fizzy hackatime lobsters mastodon pingcrm react-starter-kit redprints-cfp rubygems writebook].freeze
MAIN = "789de24219c651d2d425fbf6b7985708c5047858"
TREES = { "o" => "b8630fc469cb562f6dbd2a9bbe45ec463034be6b", "c" => "bb94aeff1acb49bdd6664f6c7fff4ac4d6930368" }.freeze
wanted = [MAIN, MAIN, TREES.fetch(arm), TREES.fetch(arm)]
mode = phase.end_with?("yjit") ? "yjit" : "interpreter"
ir = phase.start_with?("ir")
median = ->(xs) { s = xs.sort; (s[(s.size - 1) / 2] + s[s.size / 2]) / 2.0 }
geo = ->(xs) { Math.exp(xs.sum { Math.log(_1) } / xs.size) }
pct = ->(r, d = 2) { format("%+.#{d}f%%", (r - 1) * 100).sub("-", "−") }
rubies = []
sql = { change: [], aa: [] }
dropped = []
wider = []
ops = APPS.flat_map do |app|
  files = labels.map { "#{out}/#{phase}/#{app}/#{_1}/#{app}-#{mode}.json" }
  missing = files.reject { File.exist?(_1) }
  next warn("INCOMPLETE #{app}: #{missing.map { |f| f.split("/")[-2] }.join(" ")}") || [] if missing.any?
  runs = files.map { JSON.parse(File.read(_1)) }
  rubies.concat(runs.map { _1["ruby"] })
  raise "#{app}: trees #{runs.map { _1["rails"] }}" unless runs.map { _1["rails"] } == wanted
  if ir # cpu-census doesn't compare dependency locks; the object runs did, so the lock must be theirs
    checked = labels.map { JSON.parse(File.read("#{out}/alloc-interp/#{app}/#{_1}/#{app}-interpreter.json"))["lock_sha256"] }
    raise "#{app}: lock is not the object run's" unless runs.map { _1["lock_sha256"] } == checked
  end
  raise "#{app}: mode" unless runs.all? { _1["mode"] == mode }
  files.each do |f|
    meta = JSON.parse(File.read(File.join(File.dirname(f), "meta.json")))["runs"].last
    raise "#{f}: lock differs outside Rails" if meta["dependencies_outside_rails_match_base"]&.value?(false)
    raise "#{f}: failed run" if meta["failed"]&.any?
    raise "#{f}: brk overflow" if File.read(f.sub(/json\z/, "log")).include?("brk segment overflow")
  end
  raise "#{app}: duplicate operations" if runs.any? { |r| r["workloads"].map { _1["workload"] }.then { |n| n.uniq != n } }
  rows = runs.map { |r| r["workloads"].to_h { |w| [w["workload"], w] } }
  raise "#{app}: workloads differ" unless rows.map { _1.keys.sort }.uniq.one?
  rows[0].keys.filter_map do |name|
    ws = rows.map { _1[name] }
    if ir
      flat = ws.each_slice(2).map { |pair| pair.select { _1["jit_flat"] }.map { _1["ir_per_op"] } }
      wider << { app:, v: flat.map { _1.sum / _1.size } } if flat.none?(&:empty?)
    end
    if ir && !ws.all? { _1["jit_flat"] }
      dropped << "#{app} #{name}"
      next
    end
    if ws[0]["sql"]
      d = ws.map { _1["sql"]["digest"] }
      sql[:change] << "#{app} #{name}" if d[0] != d[2]
      sql[:aa] << "#{app} #{name}" if d[0] != d[1] || d[2] != d[3]
    end
    v = ws.map { ir ? _1["ir_per_op"] : median.(_1["gc_enabled_objects_per_op"]) }
    { app:, name:, kind: ws[0]["kind"], v:, gc: ws.map { _1["gc_runs"] } }
  end
end
raise "Ruby pins: #{rubies.uniq}" unless rubies.uniq.one?
sum = ->(rows, i) { rows.sum { _1[:v][i] } }
ratio = ->(rows) { (sum.(rows, 0) + sum.(rows, 1)) / (sum.(rows, 2) + sum.(rows, 3)) }
aa = ->(rows, i) { sum.(rows, i + 1) / sum.(rows, i) }
unit = ir ? 1e6 : 1
fmt = ->(x) { ir ? format("%.1f M", x / unit) : x.round.to_s.gsub(/(\d)(?=(\d{3})+$)/, '\1,') }
puts "#{phase}: #{rubies.first}; #{ops.size} operations"
puts "| App | Operations | #{ir ? "Instructions" : "Objects"} per operation, without → with | Change | A/A with, without | Operations down / up beyond A/A |"
puts "| --- | ---: | ---: | ---: | ---: | ---: |"
beyond = lambda do |o|
  w, w2, x, x2 = o[:v]
  noise = [(w - w2).abs, (x - x2).abs].max
  d = (w + w2 - x - x2) / 2
  next 0 unless d.abs > noise && ([w, w2].max < [x, x2].min || [w, w2].min > [x, x2].max)
  d <=> 0
end
groups = ops.group_by { _1[:app] }
line = lambda do |label, rows|
  n = rows.size.to_f
  signs = rows.map(&beyond)
  puts "| #{label} | #{rows.size} | #{fmt.((sum.(rows, 2) + sum.(rows, 3)) / 2 / n)} → #{fmt.((sum.(rows, 0) + sum.(rows, 1)) / 2 / n)} | #{pct.(ratio.(rows))} | #{pct.(aa.(rows, 0))}, #{pct.(aa.(rows, 2))} | #{signs.count(-1)} / #{signs.count(1)} |"
end
groups.each { |app, rows| line.(app, rows) }
line.("**All operations summed**", ops)
apps = groups.values
puts "| **Every app counted the same** | #{apps.size} apps | | **#{pct.(geo.(apps.map(&ratio)))}** | #{pct.(geo.(apps.map { aa.(_1, 0) }))}, #{pct.(geo.(apps.map { aa.(_1, 2) }))} | |"
each_op = ops.map { ratio.([_1]) }
requests = ops.reject { %w[job mailer].include?(_1[:kind].to_s) }
puts
puts "Median operation #{pct.(median.(each_op))}, range #{pct.(each_op.min)} to #{pct.(each_op.max)}; median A/A #{pct.(median.(ops.map { aa.([_1], 0) }))}, #{pct.(median.(ops.map { aa.([_1], 2) }))}"
puts "Requests only (#{requests.size}): median #{pct.(median.(requests.map { ratio.([_1]) }))}, every app the same #{pct.(geo.(requests.group_by { _1[:app] }.values.map(&ratio)))}"
puts "Up beyond A/A: #{ops.select { beyond.(_1) == 1 }.map { "#{_1[:app]} #{_1[:name]} #{pct.(ratio.([_1]))}" }.join("; ")}"
puts "SQL digest differs between trees: #{sql[:change].size} #{sql[:change]}; within a tree: #{sql[:aa].size} #{sql[:aa]}" unless ir
puts "Not JIT-flat, left out: #{dropped.size} #{dropped.join(", ")}" if ir
puts "GC runs in a window: #{ops.flat_map { _1[:gc] }.tally}" if ir
if mode == "yjit" && ir # an observation beside the claim: it has no A/A of its own
  by_app = wider.group_by { _1[:app] }
  puts "At least one flat run in each tree, flat runs only: #{wider.size} operations in #{by_app.size} apps, " \
    "every app the same #{pct.(geo.(by_app.values.map { |r| r.sum { _1[:v][0] } / r.sum { _1[:v][1] } }))}, median #{pct.(median.(wider.map { _1[:v][0] / _1[:v][1] }))}"
end
if tsv
  File.write(tsv, "app\tkind\toperation\twith\twith2\twithout\twithout2\tchange_pct\n" +
    ops.map { |o| [o[:app], o[:kind], o[:name], *o[:v].map { _1.round(2) }, ((ratio.([o]) - 1) * 100).round(3)].join("\t") + "\n" }.join)
end
