# frozen_string_literal: true

# ir_table.rb DIR: request_ir.sh's runs as a table. Instructions and objects per request, main twice, and what YJIT compiled meanwhile.
require "json"
runs = Dir["#{ARGV[0]}/*.log"].to_h do |file|
  log = File.read(file)
  row = log[/^RESULT (.*)/, 1] && JSON.parse($1)
  ir = log[/Collected : (\d+)/, 1]
  [File.basename(file, ".log"), row && ir && row.merge("ir" => ir.to_f / row["calls"].to_i)]
end
percent = ->(a, b) { format("%+.2f%%", 100.0 * (a - b) / b) }
runs.keys.filter_map { _1[/(.*)-branch\z/, 1] }.sort.each do |key|
  main, branch, again = %w[main1 branch main2].map { runs["#{key}-#{_1}"] }
  next puts("#{key}: not finished") unless main && branch && again
  compiled = [main, branch, again].map { |r| r["jit_after"].zip(r["jit_before"]).map { _1 - _2 }.join("/") }.join(" ")
  puts "#{key.ljust(46)} #{format("%.2f M", main["ir"] / 1e6)} -> #{format("%.2f M", branch["ir"] / 1e6)} #{percent.(branch["ir"], main["ir"])}  A/A #{percent.(again["ir"], main["ir"])}  " \
    "objects #{main["objects"]} -> #{branch["objects"]} (A/A #{again["objects"]})  compiled #{compiled}"
end
