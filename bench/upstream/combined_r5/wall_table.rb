# frozen_string_literal: true

# ruby wall_table.rb OUT/wall [--tsv FILE]: the time cohort by wall-rule.md.
require "json"

root = ARGV.fetch(0)
APPS = %w[blog campfire casa fizzy hackatime lobsters mastodon pingcrm react-starter-kit redprints-cfp rubygems writebook].freeze
TREES = { "w" => "789de24219c651d2d425fbf6b7985708c5047858", "o" => "b8630fc469cb562f6dbd2a9bbe45ec463034be6b" }.freeze
ARMS = %w[w w2 o o2].freeze
T7 = 2.3646 # two-sided 95%, 7 degrees of freedom (8 blocks)

mean = ->(xs) { xs.sum / xs.size.to_f }
pct = ->(log) { format("%+.1f%%", (Math.exp(log) - 1) * 100).sub("-", "−") }
rounds = Dir["#{root}/*/r??-w"].map { File.basename(_1)[1, 2].to_i }.uniq.sort
blocks = rounds.each_slice(2).to_a
data = APPS.to_h do |app|
  [app, rounds.to_h do |r|
    [r, ARMS.to_h do |arm|
      dir = format("%s/%s/r%02d-%s", root, app, r, arm)
      file = "#{dir}/#{app}-yjit.json"
      next [arm, nil] unless File.exist?(file)
      j = JSON.parse(File.read(file))
      raise "#{file}: tree" unless j["rails"] == TREES.fetch(arm[0])
      raise "#{file}: lock" if JSON.parse(File.read("#{dir}/meta.json"))["runs"].last["dependencies_outside_rails_match_base"].value?(false)
      [arm, { ms: j["windows"].sum { _1["ms"] } / j["windows"].size / j["ops"], gc: j["windows"].sum { _1["gc_ms"] } / j["windows"].sum { _1["ms"] },
        pass: j["gate"] == "pass", flat: j["windows"].count { _1["flat"] }, n: j["windows"].size, order: j["pid"], finished: File.mtime(file) }]
    end]
  end]
end
missing = data.flat_map { |app, rs| rs.flat_map { |r, arms| arms.select { _2.nil? }.keys.map { "#{app} r#{r} #{_1}" } } }
puts "Missing processes: #{missing.size} #{missing.first(10)}"
effect = ->(a) { Math.log((a["w"][:ms] + a["w2"][:ms]) / (a["o"][:ms] + a["o2"][:ms])) }
aa_w = ->(a) { Math.log(a["w2"][:ms] / a["w"][:ms]) }
aa_o = ->(a) { Math.log(a["o2"][:ms] / a["o"][:ms]) }
interval = lambda do |xs|
  m = mean.(xs)
  sd = Math.sqrt(xs.sum { (_1 - m)**2 } / (xs.size - 1))
  t = xs.size == 8 ? T7 : { 2 => 12.706, 3 => 4.303, 4 => 3.182, 5 => 2.776, 6 => 2.571, 7 => 2.447 }.fetch(xs.size)
  [m, m - t * sd / Math.sqrt(xs.size), m + t * sd / Math.sqrt(xs.size)]
end
# One value per block: the mean over its two rounds and every app.
overall = ->(f, apps = APPS) { interval.(blocks.map { |b| mean.(b.flat_map { |r| apps.map { |app| f.(data[app][r]) } }) }) }
show = ->(iv) { "#{pct.(iv[0])} [#{pct.(iv[1])}, #{pct.(iv[2])}]" }
abort "incomplete" if missing.any? && !ENV["PARTIAL"]
puts "Rounds #{rounds.size}, blocks #{blocks.size}, processes #{rounds.size * APPS.size * 4}"
puts "| App | ms per operation, without → with | Time, with against without [95%] | A/A with | A/A without | GC share without → with | Processes JIT-flat throughout |"
puts "| --- | ---: | --- | --- | --- | ---: | ---: |"
APPS.each do |app|
  arms = rounds.map { data[app][_1] }
  avg = ->(k, *names) { mean.(arms.flat_map { |a| names.map { |n| a[n][k] } }) }
  puts "| #{app} | #{format("%.2f → %.2f", avg.(:ms, "o", "o2"), avg.(:ms, "w", "w2"))} | #{show.(overall.(effect, [app]))} | #{show.(overall.(aa_w, [app]))} | #{show.(overall.(aa_o, [app]))} | " \
    "#{format("%.1f%% → %.1f%%", avg.(:gc, "o", "o2") * 100, avg.(:gc, "w", "w2") * 100)} | #{arms.sum { |a| a.values.count { _1[:pass] } }}/#{arms.size * 4} |"
end
puts "| **Every app counted the same** | | **#{show.(overall.(effect))}** | #{show.(overall.(aa_w))} | #{show.(overall.(aa_o))} | | |"
strict = APPS.flat_map { |app| rounds.filter_map { |r| [app, effect.(data[app][r])] if data[app][r].values.all? { _1[:pass] } } }.group_by(&:first).transform_values { |v| v.map(&:last) }
puts
puts "Strict gate: #{strict.values.sum(&:size)} of #{APPS.size * rounds.size} blocks of four in #{strict.size} apps#{": " + pct.(mean.(strict.values.map(&mean))) + ", every app the same (" + strict.map { |a, v| "#{a} #{v.size}" }.join(", ") + ")" if strict.any?}"
order = ->(app, r) { data[app][r]["w"][:finished] < data[app][r]["o"][:finished] ? "with first" : "without first" }
APPS.product(rounds).group_by { |app, r| order.(app, r) }.each { |k, v| puts "#{k}: #{pct.(mean.(v.map { |app, r| effect.(data[app][r]) }))} (#{v.size} blocks of four)" }
puts "Per pair of rounds: #{blocks.map { |b| pct.(mean.(b.flat_map { |r| APPS.map { |app| effect.(data[app][r]) } })) }.join(", ")}"
if (i = ARGV.index("--tsv"))
  File.write(ARGV[i + 1], "app\tround\tarm\tms_per_op\tgc_share\tgate\tflat_windows\n" + APPS.flat_map { |app| rounds.flat_map { |r| ARMS.map { |arm| d = data[app][r][arm]
    [app, r, arm, d[:ms].round(5), d[:gc].round(5), d[:pass] ? "pass" : "fail", d[:flat]].join("\t") + "\n" } } }.join)
end
