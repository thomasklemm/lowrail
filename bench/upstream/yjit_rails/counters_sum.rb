# stats_sum.rb DIR: YJIT counters per request, each window weighted the same, per app
require "json"
runs = Dir["#{ARGV[0]}/*.json"].sort.map { JSON.parse(File.read(_1)).merge("label" => File.basename(_1, ".json")) }
keys = runs.flat_map { |r| r["windows"].flat_map { _1["stats"].keys } }.uniq
mean = ->(r, k) { r["windows"].sum { _1["stats"][k].to_f } / r["windows"].size }
puts (["counter".ljust(44)] + runs.map { _1["label"][0, 9].rjust(10) }).join
rows = keys.map { |k| [k, runs.map { |r| mean.(r, k) }] }.sort_by { |_, v| -v.sum }
rows.first(Integer(ARGV[1] || 70)).each { |k, v| puts k.ljust(44) + v.map { format("%10.1f", _1) }.join }
