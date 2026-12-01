# ruby count_table.rb DIR : protected sends per iteration per benchmark, top callees.
require "json"
Dir[File.join(ARGV[0], "*.json")].sort.each do |f|
  j = JSON.parse(File.read(f))
  n = j["itrs"]
  top = j["sites"].group_by { _1["callee"] }.map { |c, s| [c, s.sum { _1["ok"] + _1["denied"] } / n] }.sort_by { -_2 }.first(3)
  printf("%-15s %10.1f per itr  denied %d  warm itr %.3fs  %s\n", File.basename(f, ".json"), j["per_itr"],
         j["sites"].sum { _1["denied"] }, j["warmup_times"].last, top.map { "#{_1} #{_2}" }.join("; "))
end
