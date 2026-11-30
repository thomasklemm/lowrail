# Summarizes run.rb output: per app and segment, the base mean and head-base / base2-base (A/A) differences of the
# means with bootstrap 95% intervals over the per-worker values. A change is claimed only when the A/A interval
# contains 0 and the head interval excludes it.
#
#   ruby report.rb DIR > DIR/table.md
require "json"

dir = ARGV.fetch(0)
rows = Dir[File.join(dir, "*.jsonl")].flat_map { |f| File.readlines(f).map { JSON.parse(_1).merge("arm" => File.basename(f).split(".")[1]) } }
abort "no data in #{dir}" if rows.empty?
rng = Random.new(42)
mean = ->(a) { a.sum.fdiv(a.size) }
ci = lambda do |a, b|
  d = Array.new(2000) { mean.(Array.new(a.size) { a[rng.rand(a.size)] }) - mean.(Array.new(b.size) { b[rng.rand(b.size)] }) }.sort
  [d[50], d[1949]]
end
fmt = ->(x) { x.abs >= 100 ? x.round.to_s : format("%.1f", x) }
first = rows.first
puts "Ruby: #{first["ruby"]}, #{first["jit"]}. Per worker after fork; mean of the base arm, then head − base and the"
puts "A/A (base2 − base) as differences of means [bootstrap 95% interval]. **bold**: A/A interval contains 0 and the"
puts "head interval excludes it.\n\n"
puts "| App | Segment | Metric | n (base/head/base2) | base | head − base | A/A |"
puts "| --- | --- | --- | --- | ---: | ---: | ---: |"
rows.group_by { _1["app"] }.sort.each do |app, app_rows|
  %w[first cycle1 cycle2 all].each do |seg|
    %w[cpu_ms wall_ms attr_cpu_ms objects].each do |metric|
      vals = %w[base head base2].to_h { |arm| [arm, app_rows.select { _1["arm"] == arm && _1[seg] }.map { _1[seg][metric].to_f }] }
      next if vals.values.any?(&:empty?)
      head, aa = ci.(vals["head"], vals["base"]), ci.(vals["base2"], vals["base"])
      dh, da = mean.(vals["head"]) - mean.(vals["base"]), mean.(vals["base2"]) - mean.(vals["base"])
      claim = aa[0] <= 0 && aa[1] >= 0 && (head[0] > 0 || head[1] < 0)
      base = mean.(vals["base"])
      h = "#{fmt.(dh)} (#{format("%+.1f%%", 100 * dh / base)}) [#{fmt.(head[0])}, #{fmt.(head[1])}]"
      h = "**#{h}**" if claim
      puts "| #{app} | #{seg} | #{metric} | #{vals.values.map(&:size).join("/")} | #{fmt.(base)} | #{h} | " \
        "#{fmt.(da)} (#{format("%+.1f%%", 100 * da / base)}) [#{fmt.(aa[0])}, #{fmt.(aa[1])}] |"
    end
  end
end
