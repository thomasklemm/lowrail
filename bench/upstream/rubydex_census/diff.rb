# frozen_string_literal: true

# Candidates removed and added between two census runs, per app.
#   ruby diff.rb BASE_DIR HEAD_DIR [--list]
require "json"

base, head, list = ARGV
totals = [0, 0, 0, 0]
Dir[File.join(head, "*.json")].reject { _1.include?(".classified") }.sort.each do |path|
  app = File.basename(path, ".json")
  b = JSON.parse(File.read(File.join(base, "#{app}.json")))["candidates"].to_h { [_1["name"], _1] }
  h = JSON.parse(File.read(path))["candidates"].to_h { [_1["name"], _1] }
  removed = b.keys - h.keys
  added = h.keys - b.keys
  totals[0] += b.size; totals[1] += h.size; totals[2] += removed.size; totals[3] += added.size
  puts "#{app}: #{b.size} -> #{h.size} (-#{removed.size} +#{added.size})"
  next unless list
  removed.sort.each { puts "  - #{_1}  #{b[_1]["locations"].first}" }
  added.sort.each { puts "  + #{_1}  #{h[_1]["locations"].first}" }
end
puts "total: #{totals[0]} -> #{totals[1]} (-#{totals[2]} +#{totals[3]})"
