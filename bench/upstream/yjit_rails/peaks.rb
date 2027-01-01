# frozen_string_literal: true

# Rails methods by their inclusive share of the workloads where they cost most: the mean of their five highest, one per
# workload. Framework frames that wrap a whole request are cut by MAX (percent).
#   ruby peaks.rb REDUCED.json PATH_REGEXP [LIMIT] [MAX]
require "json"
file, path, limit, max = ARGV
path = Regexp.new(path)
rows = Hash.new { |h, k| h[k] = [] }
JSON.parse(File.read(file)).each do |run|
  run["windows"].each do |w|
    next if w["samples"] < 500
    w["inclusive"].each do |name, n|
      next unless name =~ %r{/bundler/gems/rails-\h+/(.*?)(?::\d+)?\z} && $1.match?(path)
      rows["#{$1.sub(%r{/lib/(?:active_\w+|action_\w+)?}, " ")} #{name.delete_prefix("[JIT] ")[/\A[^@]+/]}"] << [100.0 * n / w["samples"], "#{run["app"]} #{w["name"]}"]
    end
  end
end
rows.transform_values { |v| v.sort_by { -_1[0] } }.map { |k, v| [k, v.first(5).sum(&:first) / 5, v] }
  .select { _2 < Float(max || 8) }.sort_by { -_2 }.first(Integer(limit || 50))
  .each { |k, top, v| puts format("%5.2f%%  max %5.2f%% %-44s %3d>=.5%%  %s", top, *v[0][0..1], v.count { _1[0] >= 0.5 }, k) }
