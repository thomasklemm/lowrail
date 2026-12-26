# cmp.rb A.tsv B.tsv [filter]: classifies each case whose result differs.
#   EXC      one side raised, or both raised differently
#   CONTENT  different records
#   ORDER    the same records in another order
#   QUERIES  the same records, another number of queries (load/read phases or total)
#   DEP      only the deprecations differ
def load(path)
  File.foreach(path).to_h do |l|
    name, result, *rest = l.chomp.split("\t")
    [name, { result: result.to_s, meta: rest.reject { |x| x.start_with?("dep=") }, dep: rest.find { |x| x.start_with?("dep=") } }]
  end
end

def split_counts(result)
  r, phases = result.split(/\t?(?=load=\d+ read=\d+\z)/)
  [r, phases]
end

a, b = load(ARGV[0]), load(ARGV[1])
filter = ARGV[2] && Regexp.new(ARGV[2])
groups = Hash.new { |h, k| h[k] = [] }
(a.keys | b.keys).each do |name|
  next if filter && name !~ filter
  x, y = a[name], b[name]
  next groups["MISSING"] << [name, x.inspect, y.inspect] unless x && y
  xr, xc = x[:result].split(/(?= load=\d+ read=\d+\z)/).then { |r, c| [r, c] }
  yr, yc = y[:result].split(/(?= load=\d+ read=\d+\z)/).then { |r, c| [r, c] }
  xr = x[:result].sub(/\tload=.*\z/, ""); yr = y[:result].sub(/\tload=.*\z/, "")
  xc = [x[:result][/load=\d+ read=\d+/], x[:meta]]; yc = [y[:result][/load=\d+ read=\d+/], y[:meta]]
  kind =
    if xr != yr
      if xr.start_with?("!") || yr.start_with?("!") then "EXC"
      elsif xr.scan(/[\w:]+#[\d-]+[^\s,\]\}]*/).sort == yr.scan(/[\w:]+#[\d-]+[^\s,\]\}]*/).sort &&
            xr.gsub(/[\w:]+#[\d-]+[^\s,\]\}]*/, "") == yr.gsub(/[\w:]+#[\d-]+[^\s,\]\}]*/, "") then "ORDER"
      else "CONTENT"
      end
    elsif xc != yc then "QUERIES"
    elsif x[:dep] != y[:dep] then "DEP"
    end
  groups[kind] << [name, "#{xr} #{xc.flatten.join(' ')} #{x[:dep]}", "#{yr} #{yc.flatten.join(' ')} #{y[:dep]}"] if kind
end
groups.each { |k, v| puts "#{k}: #{v.size}" }
verbose = ENV["V"]
groups.each do |k, v|
  next if k == "QUERIES" && !verbose
  puts "\n## #{k}"
  v.each { |n, x, y| puts "#{n}\n  A: #{x[0, 1200]}\n  B: #{y[0, 1200]}" }
end
if groups["QUERIES"].any?
  puts "\n## QUERIES (name A B)"
  groups["QUERIES"].each { |n, x, y| puts "#{n}\t#{x[/load=\d+ read=\d+/] || x[/q=\d+/]}\t#{y[/load=\d+ read=\d+/] || y[/q=\d+/]}" }
end
