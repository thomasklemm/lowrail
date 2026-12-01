# ruby probe_diff.rb main.json rf2.json: differences between the probes, with consumes? and filter call counts
# (the walks RF2 removes) compared separately from what subscribers receive, logs and reported errors.
require "json"
a = JSON.parse(File.read(ARGV[0])); b = JSON.parse(File.read(ARGV[1]))
raise "case lists differ" unless a.map(&:first) == b.map(&:first)
strip = ->(v) { v = Marshal.load(Marshal.dump(v)); calls = []; if v[0].is_a?(Array) && v[0].all? { _1.is_a?(Array) }
  v[0].each { |s| calls << s[2] if s.size == 3; s.pop if s.size == 3 }; end; calls << v[2] if v.size == 4 && !v[0].nil?; v[2] = nil if v.size == 4; [v, calls] }
same = calls_only = 0; other = []
a.zip(b).each do |(k, x), (_, y)|
  if x == y then same += 1; next; end
  sx, cx = strip.(x); sy, cy = strip.(y)
  if sx == sy then calls_only += 1 else other << [k, x, y] end
end
puts "cases #{a.size}: identical #{same}, only consumes?/filter call counts differ #{calls_only}, other #{other.size}"
other.each { |k, x, y| puts k.inspect, "  main: #{x.to_json}", "  rf2:  #{y.to_json}" }
