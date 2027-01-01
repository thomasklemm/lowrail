# campfire_objects.rb DIR : median objects per operation (GC on) from script/census run, labels obase obase2 opatch opatch2.
require "json"
dir = ARGV.fetch(0)
%w[interpreter zjit].each do |mode|
  runs = %w[obase obase2 opatch opatch2].to_h do |l|
    j = JSON.parse(File.read(File.join(dir, l, "campfire-#{mode}.json")))
    [l, j.fetch("workloads").to_h { |w| [w["workload"], w["gc_enabled_objects_per_op"].sort[1]] }]
  end
  puts "#{mode}\tmaster\tmaster\tbranch\tbranch\tchange"
  runs["obase"].each_key do |w|
    v = runs.values.map { _1[w] }
    b = (v[0] + v[1]) / 2.0; c = (v[2] + v[3]) / 2.0
    puts [w, *v, format("%+.1f (%+.2f%%)", c - b, (c - b) * 100 / b)].join("\t")
  end
end
