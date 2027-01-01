# frozen_string_literal: true

# Share of each workload's samples with a method matching REGEXP anywhere on the stack.
#   ruby share.rb REDUCED.json REGEXP [MIN_PERCENT]     REGEXP sees "method@path", such as "^advance@.*time/calculations"
# A sample counts once per matching method, so match one method, or methods that don't call each other.
require "json"
file, regexp, min = ARGV
regexp = Regexp.new(regexp)
rows = JSON.parse(File.read(file)).flat_map do |run|
  run["windows"].map { |w| [run["app"], w["name"], w["ms"], 100.0 * w["inclusive"].sum { |name, n| name.delete_prefix("[JIT] ").sub(/:\d+\z/, "").match?(regexp) ? n : 0 } / w["samples"]] }
end
rows.select { _4 >= Float(min || 0.2) }.sort_by { -_4 }.each { puts format("%-13s %-40s %7.1f ms %6.2f%%", *_1) }
apps = rows.group_by { _1[0].delete_prefix("ce2-") }
puts format("mean of %d apps %.3f%%, %d of %d workloads at least 0.2%%", apps.size, apps.sum { |_, r| r.sum(&:last) / r.size } / apps.size, rows.count { _4 >= 0.2 }, rows.size)
