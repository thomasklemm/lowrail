# outcomes_diff.rb DIR_A DIR_B: per-test outcome differences between two docuseal-suite runs, plus deprecation lines.
require "json"
load_tests = ->(d) { Dir["#{d}/outcomes.json*"].map { JSON.parse(File.read(_1))["tests"] }.reduce({}, :merge) }
a, b = ARGV.map(&load_tests)
puts "#{ARGV[0]}: #{a.size} tests #{a.values.group_by { _1["result"] }.transform_values(&:size)}"
puts "#{ARGV[1]}: #{b.size} tests #{b.values.group_by { _1["result"] }.transform_values(&:size)}"
(a.keys | b.keys).sort.each do |t|
  ra, rb = a.dig(t, "result"), b.dig(t, "result")
  puts "DIFF #{t}: #{ra.inspect} -> #{rb.inspect} #{b.dig(t, "failure") || a.dig(t, "failure")}" if ra != rb
end
dep = ->(d) { File.read("#{d}/rspec.log").scan(/DEPRECATION WARNING: (.*?)(?: \(called from ([^)]*)\))?$/).map { |m, at| [m.gsub(/\d+/, "N"), at.to_s.sub(/:\d+$/, "").sub(/.*\.corpus\/[^\/]+\//, "")] }.tally }
da, db = ARGV.map(&dep)
(db.keys - da.keys).each { |k| puts "NEW DEPRECATION x#{db[k]}: #{k[0]} [#{k[1]}]" }
(da.keys - db.keys).each { |k| puts "GONE DEPRECATION x#{da[k]}: #{k[0]} [#{k[1]}]" }
