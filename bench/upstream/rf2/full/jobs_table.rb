# frozen_string_literal: true

# Callgrind instructions and objects per call from run_jobs.sh: base main against L, H2 and U, per case, logger
# level and mode. Base is the mean of each run's two main processes, A/A their spread; bold when the tool claims it.
#   ruby jobs_table.rb DIR   (DIR holds L-info-4010, U-warn-zjit, ...)
require "json"
dir = ARGV.fetch(0)
shapes = %w[L H2 U]
num = ->(x) { x.round.to_s.reverse.scan(/\d{1,3}/).join(",").reverse }
pct = ->(x) { format("%+.2f%%", x * 100).sub("-", "−") }
obj = ->(x) { x.nil? ? "–" : x.round.to_s }
puts "| Case | Logger | Mode | main Ir | #{shapes.map { "#{_1} Δ (A/A)" }.join(" | ")} | Objects main / #{shapes.join(" / ")} |"
puts "| --- | --- | --- | ---: |#{" ---: |" * shapes.size} --- |"
%w[info warn].each do |level|
  [["4010", %w[interp yjit]], ["zjit", %w[zjit]]].each do |cell, modes|
    runs = shapes.to_h do |s|
      path = File.join(dir, "#{s}-#{level}-#{cell}", "results.json")
      [s, File.exist?(path) ? JSON.parse(File.read(path)) : nil]
    end
    first = runs.values.find(&:itself) or next
    first["instructions"].keys.select { _1.start_with?(*modes) }.each do |key|
      mode, name = key.split(" ", 2)
      cells = shapes.map do |s|
        i = runs[s] && runs[s]["instructions"][key]
        next "–" unless i
        d = pct.(i["change"])
        d = "**#{d}**" if i["claim"]
        d += " (not JIT-flat)" if i.dig("jit", "flat") == false
        "#{d} (#{format("%.2f%%", i["aa"] * 100)})"
      end
      o = first["objects"][key]
      objs = [o["base1"] == o["base2"] ? o["base"] : nil] + shapes.map { runs[_1] && runs[_1]["objects"][key]["candidate"] }
      puts "| #{name} | #{level} | #{mode} | #{num.(first["instructions"][key]["base"])} | #{cells.join(" | ")} | #{objs.map(&obj).join(" / ")} |"
    end
  end
end
