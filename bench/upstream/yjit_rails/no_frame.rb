# frozen_string_literal: true

# no_frame.rb REDUCED.json [N]: what the samples without a compiled Ruby frame are, by C function; means as in rank.rb.
require "json"
runs = JSON.parse(File.read(ARGV[0]))
apps = runs.group_by { _1["app"].delete_prefix("ce2-") }
sums = Hash.new(0.0)
apps.each_value do |list|
  windows = list.flat_map { _1["windows"] }
  windows.each { |w| w["rows"].each { |site, kind, name, n| sums[[kind, name]] += 100.0 * n / w["samples"] / windows.size / apps.size if site == "(no compiled frame)" } }
end
puts format("%.2f%% in all", sums.values.sum)
sums.sort_by { -_2 }.first(Integer(ARGV[1] || 20)).each { |(kind, name), share| puts format("%6.2f%%  %-9s %s", share, kind, name) }
