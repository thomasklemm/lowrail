# frozen_string_literal: true

# ruby net.rb MERGED MODE LIMIT APP|all [WORKLOAD]
# Net self instructions per method, main minus old, mean of both twins, as % of the old operation. The A/A column is the
# larger difference within a twin. With `all`, every operation has equal weight and JIT windows that did not settle are left out.
require "json"

root, mode, limit, app, only = ARGV
arms = %w[cold cold2 cm cm2].map do |label|
  Dir["#{root}/#{label}/#{app == "all" ? "*" : app}-#{mode}.json"].flat_map do |file|
    run = JSON.parse(File.read(file))
    run["workloads"].map { |w| [[run["app"], w["workload"]], w] }
  end.to_h
end
keys = arms.first.keys.select { |k| (!only || k.last == only) && arms.all? { _1.key?(k) && _1[k]["jit_flat"] } }
abort "no settled operations" if keys.empty?
net = Hash.new { |h, k| h[k] = [0.0] * 4 }
keys.each do |key|
  base = (arms[0][key]["ir_per_op"] + arms[1][key]["ir_per_op"]) / 2
  arms.each_with_index do |arm, i|
    arm[key]["methods"].each do |m|
      name = m["method"].gsub(/0x\h+/, "").sub(/_app_views_(.+?)___?\d+_\d+/, 'view \1')
      file = m["file"].sub(%r{GEM/(?:bundler/)?gems/([a-z_-]+?)-[\d.]+[^/]*/}, 'GEM/\1/')
      net["#{file} #{name}"][i] += 100 * m["self_ir_per_op"] / base / keys.size
    end
  end
end
puts "#{keys.size} operations; net%\tA/A\told%\tmain%\tmethod"
rows = net.map { |k, (a, b, x, y)| [(x + y - a - b) / 2, [(a - b).abs, (x - y).abs].max, (a + b) / 2, (x + y) / 2, k] }.sort_by { -_1[0] }
(rows.first(Integer(limit)) + rows.last(Integer(limit))).each { |r| puts format("%+.4f\t%.4f\t%.3f\t%.3f\t%s", *r) }
