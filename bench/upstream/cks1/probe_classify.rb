# Classifies every differing probe row (main vs branch) by the fields that differ.
# ruby probe_classify.rb main-PASS.txt cks1-PASS.txt
a, b = ARGV.map { File.readlines(_1, chomp: true) }
abort "row counts differ" unless a.size == b.size
counts = Hash.new(0)
a.zip(b).each do |x, y|
  next if x == y
  fx, fy = x.split(" ; "), y.split(" ; ")
  fields = fx.each_index.reject { fx[_1] == fy[_1] }.map { fx[_1][/\A[a-z0-9]+=?/] || "f#{_1}" }
  counts["#{fx[2]}: #{fields.join(",")}"] += 1
end
puts "#{a.size} rows, #{a.zip(b).count { _1 != _2 }} differ"
counts.sort.each { |k, v| puts format("%4d  %s", v, k) }
