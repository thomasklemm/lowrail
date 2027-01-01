# frozen_string_literal: true

# ruby join_parts.rb OUT APP MODE  Joins the groups of cpu_parts.sh, OUT/parts/APP.N/APP/ARM, into OUT/APP/ARM.
require "json"
require "fileutils"
out, app, mode = ARGV
%w[cm cold cm2 cold2].each do |arm|
  parts = Dir["#{out}/parts/#{app}.*/#{app}/#{arm}/#{app}-#{mode}.json"].sort_by { _1[/#{app}\.(\d+)/, 1].to_i }.map { JSON.parse(File.read(_1)) }
  abort "#{arm}: #{parts.size} of #{Dir["#{out}/parts/#{app}.*"].size} groups" if parts.size != Dir["#{out}/parts/#{app}.*"].size
  abort "#{arm}: groups differ" unless parts.map { _1.values_at("rails", "ruby", "lock_sha256") }.uniq.one?
  FileUtils.mkdir_p("#{out}/#{app}/#{arm}")
  File.write("#{out}/#{app}/#{arm}/#{app}-#{mode}.json", JSON.generate(parts[0].merge("workloads" => parts.flat_map { _1["workloads"] })) + "\n")
end
