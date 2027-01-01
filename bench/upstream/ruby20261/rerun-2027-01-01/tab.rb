# tab.rb OUT: one line per benchmark-driver run and a summary per set (ratios to the first-named baseline).
require "json"
rows = Hash.new { |h, k| h[k] = [] }
Dir["#{ARGV[0]}/wall/*-[0-9][0-9].txt"].sort.each do |f|
  set = File.basename(f)[/\A(.+)-\d+\.txt/, 1]
  t = File.readlines(f, chomp: true).grep(/^\|/)
  names = t[0].split("|").map(&:strip)[2..]
  vals = t.find { _1.start_with?("|vm_backtrace_to_s") }.split("|").map(&:strip)[2..].map { |v| v.delete("k").to_f }
  abort "parse #{f}" unless names.size == vals.size && vals.all?(&:positive?)
  rows[set] << names.zip(vals).to_h
end
med = ->(a) { s = a.sort; (s[(s.size - 1) / 2] + s[s.size / 2]) / 2.0 }
base = { "rel" => "4.0.10" }
rows.each do |set, rs|
  b = base[set] || %w[master base].find { rs[0].key?(_1) }
  puts "\n#{set} (#{rs.size} runs; ratio to #{b}; k i/s median [min-max])"
  rs[0].keys.sort_by { |k| k == b ? 0 : 1 }.each do |k|
    v = rs.map { _1[k] }; r = rs.map { _1[k] / _1[b] }
    printf "  %-15s %.3fk [%.3f-%.3f]  %.3fx [%.3f-%.3f]  runs %s\n", k, med.(v), *v.minmax, med.(r), *r.minmax, r.map { format("%.2f", _1) }.join(" ")
  end
end
