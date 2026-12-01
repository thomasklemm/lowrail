# frozen_string_literal: true

# Wall cohorts from run_wall.sh: per request, main and shape time per call, change and A/A with their 95% intervals.
#   ruby wall_table.rb DIR   (DIR holds S-floor-gen-zjit, S-floor-fatal-zjit, S-floor-gen-yjit, ...)
require "json"
dir = ARGV.fetch(0)
pc = ->(x) { format("%+.1f%%", x * 100).sub("-", "−") }
ci = ->(a) { "[#{a.map(&pc).join(", ")}]" }
puts "| Shape | Ruby, mode | Logging | Request | main | shape | Change [95%] | A/A [95%] | Claim | JIT-flat |"
puts "| --- | --- | --- | --- | ---: | ---: | --- | --- | --- | --- |"
Dir[File.join(dir, "*-floor-*-*", "results.json")].sort.each do |path|
  shape, _, level, mode = File.basename(File.dirname(path)).split("-")
  r = JSON.parse(File.read(path))
  ruby = mode == "zjit" ? "master 0d399335b7, ZJIT" : "4.0.10, YJIT"
  r.fetch("wall").each do |name, w|
    claim = w["claim"] ? (w["change"] < 0 ? "faster" : "slower") : "no claim"
    puts "| #{shape} | #{ruby} | #{level == "gen" ? "generated" : ":fatal"} | #{name} | #{format("%.2f µs", w["base"] * 1e6)} | " \
      "#{format("%.2f µs", w["candidate"] * 1e6)} | #{pc.(w["change"])} #{ci.(w["change_ci"])} | #{pc.(w["aa"])} #{ci.(w["aa_ci"])} | " \
      "#{claim} | #{w.dig("jit", "flat") ? "yes" : "no"} |"
  end
end
