# frozen_string_literal: true

# exit_sites.rb DIR [N]: Rails lines where the traced counter rises most (counters.sh with TRACE), per operation, each workload
# counting the same within its app. The site is the innermost Ruby frame.
require "json"
files = Dir["#{ARGV[0]}/*.json"].sort
rows = Hash.new { |h, k| h[k] = {} }
files.each do |file|
  app = JSON.parse(File.read(file))
  app["windows"].each do |w|
    w["exit_sites"].each do |key, n|
      op, *frames = key.split(" <- ")
      site = frames.find { !_1.include?("<cfunc>") } or next
      next unless site.include?("/rails-")
      site = site.gsub(/0x\h+/, "0x").sub(/@.*\/rails-\h+\//, "  ")
      (rows["#{op}  #{site}"][app["app"]] ||= 0.0)
      rows["#{op}  #{site}"][app["app"]] += n / app["windows"].size
    end
  end
end
apps = files.map { File.basename(_1, ".json") }
puts apps.map { _1[0, 8].rjust(9) }.join + "     mean"
rows.map { |k, v| [k, v, v.values.sum / apps.size] }.sort_by { -_3 }.first(Integer(ARGV[1] || 25)).each { |k, v, m| puts apps.map { format("%9.2f", v[_1] || 0) }.join + format("%9.2f  ", m) + k }
