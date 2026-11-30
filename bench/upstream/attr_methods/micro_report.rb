# Summarizes micro_cohort.sh output (each round: main, cand, main per mode) like report.rb: head - base and
# base2 - base as differences of mean CPU per attribute, with bootstrap 95% intervals.
#   ruby micro_report.rb FILE...
rng = Random.new(42)
mean = ->(a) { a.sum.fdiv(a.size) }
ci = lambda do |a, b|
  d = Array.new(2000) { mean.(Array.new(a.size) { a[rng.rand(a.size)] }) - mean.(Array.new(b.size) { b[rng.rand(b.size)] }) }.sort
  [d[50], d[1949]]
end
puts "| Ruby | Mode | n | base µs/attr | head − base | A/A (base2 − base) | objects/attr base → head |"
puts "| --- | --- | ---: | ---: | ---: | ---: | --- |"
ARGV.each do |file|
  rows = File.readlines(file).map { |l| m = l.match(/^(\S+) (\S+) .*objs\/attr=([\d.]+) us\/attr=([\d.]+)/) or next; [m[1], m[2], m[3].to_f, m[4].to_f] }.compact
  rows.group_by(&:first).each do |mode, rs|
    arms = { "base" => [], "head" => [], "base2" => [] }
    rs.each_slice(3) { |b, h, b2| arms["base"] << b; arms["head"] << h; arms["base2"] << b2 }
    us = arms.transform_values { |a| a.map { _1[3] } }
    objs = arms.transform_values { |a| a.map { _1[2] }.uniq.join("/") }
    base = mean.(us["base"])
    h, a = ci.(us["head"], us["base"]), ci.(us["base2"], us["base"])
    dh, da = mean.(us["head"]) - base, mean.(us["base2"]) - base
    claim = a[0] <= 0 && a[1] >= 0 && (h[0] > 0 || h[1] < 0)
    hs = format("%+.1f (%+.1f%%) [%+.1f, %+.1f]", dh, 100 * dh / base, *h)
    puts "| #{File.basename(file, ".txt")} | #{mode} | #{us["base"].size} | #{format("%.1f", base)} | #{claim ? "**#{hs}**" : hs} | " \
      "#{format("%+.1f (%+.1f%%) [%+.1f, %+.1f]", da, 100 * da / base, *a)} | #{objs["base"]} → #{objs["head"]} |"
  end
end
