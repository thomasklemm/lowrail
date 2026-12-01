# Per-function self Ir per operation, two cg lane runs of one app and mode (measured window minus dump 1):
#   ruby fn_diff.rb A.json B.json [N]   prints the N functions whose Ir per op moved most from A to B
require "json"
def fns(json)
  d = JSON.parse(File.read(json))
  dump = ->(n) { Dir[json.sub(/\.json\z/, ".cg.#{d["pid"]}.#{n}")].first }
  read = ->(path) do
    h = Hash.new(0.0)
    IO.popen(["callgrind_annotate", "--threshold=100", "--auto=no", path], &:read).each_line do |l|
      next if l.include?("PROGRAM TOTALS")
      next unless l.chomp =~ /\A\s*([\d,]+) \([^)]*\)\s+(\S.*?)\s*(\[.*\])?\z/
      ir, name = $1.delete(",").to_f, $2
      h[name.sub(/\A.*?:/, "")] += ir
    end
    h
  end
  m, e = read.(dump.(d["attempts"].last["dump"])), read.(dump.(1))
  m.to_h { |k, v| [k, (v - e[k]) / d["ops"]] }
end
a, b = fns(ARGV[0]), fns(ARGV[1])
rows = (a.keys | b.keys).map { |k| [k, a[k] || 0, b[k] || 0] }.sort_by { -(_3 - _2).abs }
printf "%12s %12s %12s  %s\n", "A Ir/op", "B Ir/op", "B-A", "function"
rows.first(Integer(ARGV[2] || 25)).each { |k, x, y| printf "%12.0f %12.0f %+12.0f  %s\n", x, y, y - x, k }
printf "%12.0f %12.0f %+12.0f  %s\n", a.values.sum, b.values.sum, b.values.sum - a.values.sum, "TOTAL"
