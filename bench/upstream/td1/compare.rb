# frozen_string_literal: true

# Compares two single-threaded TD1 runs that replayed the same request
# sequence (same plan and seed): mean server time per request in each, their
# ratio with a 95% bootstrap interval over requests, and per category.
#
#   ruby compare.rb RUN_A RUN_B
require "json"

def rows(dir)
  Dir[File.join(dir, "server", "requests-*.jsonl")].flat_map { |f| File.readlines(f).map { JSON.parse(_1) } }
    .reject { _1["route"].start_with?("setup ") }.sort_by { _1["t0"] }
end

a, b = ARGV.first(2).map { rows(_1) }
n = [a.size, b.size].min
a = a.first(n)
b = b.first(n)
mismatch = a.zip(b).count { _1["route"] != _2["route"] }
mean = ->(list, key) { list.sum { _1[key].to_f } / list.size }
ratio = mean.(b, "wall") / mean.(a, "wall")
rng = Random.new(1)
boots = Array.new(1000) do
  idx = Array.new(n) { rng.rand(n) }
  idx.sum { b[_1]["wall"] }.to_f / idx.sum { a[_1]["wall"] }
end.sort
puts "#{ARGV[0]} vs #{ARGV[1]}: #{n} requests, #{mismatch} route mismatches"
puts format("mean server time %.3f ms -> %.3f ms, ratio %.4f (95%% %.4f..%.4f)", mean.(a, "wall") / 1e6, mean.(b, "wall") / 1e6,
  ratio, boots[25], boots[974])
cats = (a + b).flat_map { _1["cats"].keys }.uniq
cats.each do |c|
  ma = a.sum { _1["cats"].fetch(c, 0) } / n / 1e6
  mb = b.sum { _1["cats"].fetch(c, 0) } / n / 1e6
  puts format("  %-10s %.3f -> %.3f ms (%+.3f)", c, ma, mb, mb - ma)
end
