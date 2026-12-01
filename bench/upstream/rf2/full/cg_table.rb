# frozen_string_literal: true

# Callgrind instructions and objects per call from run_callgrind.sh's upstream-bench runs: base main against L and
# H2, per workload, logging level and mode. Base is the mean of each run's two main processes, A/A their spread.
#   ruby cg_table.rb DIR   (DIR holds L-floor-gen-4010, H2-fragment-gen-zjit, ...)
require "json"
dir = ARGV.fetch(0)
num = ->(x) { x.round.to_s.reverse.scan(/\d{1,3}/).join(",").reverse }
pct = ->(x) { format("%+.2f%%", x * 100).sub("-", "−") }
obj = ->(x) { x.nil? ? "?" : (x.round(1) % 1).zero? ? x.round.to_s : x.round(1).to_s }
rows = []
[["floor-gen", "generated"], ["floor-fatal", ":fatal"], ["fragment-gen", "generated"]].each do |w, level|
  [["4010", %w[interp yjit]], ["zjit", %w[zjit]]].each do |cell, modes|
    runs = %w[L H2].to_h do |s|
      path = File.join(dir, "#{s}-#{w}-#{cell}", "results.json")
      [s, File.exist?(path) ? JSON.parse(File.read(path)) : nil]
    end
    next unless runs.values.any?
    cases = runs.values.compact.first["instructions"].keys.filter_map { |k| k.split(" ", 2) if k.start_with?(*modes) }
    cases.each do |mode, name|
      key = "#{mode} #{name}"
      ir = runs.transform_values { |r| r && r["instructions"][key] }
      ob = runs.transform_values { |r| r && r["objects"][key] }
      flat = runs.values.compact.all? { |r| r.dig("instructions", key, "jit", "flat") != false }
      rows << [name, level, mode, ir, ob, flat]
    end
  end
end
puts "| Workload | Logging | Mode | main Ir | L Δ | A/A | H2 Δ | A/A | Objects main / L / H2 |"
puts "| --- | --- | --- | ---: | ---: | ---: | ---: | ---: | --- |"
rows.each do |name, level, mode, ir, ob, flat|
  cells = %w[L H2].flat_map do |s|
    i = ir[s]
    next ["–", "–"] unless i
    d = pct.(i["change"])
    d = "**#{d}**" if i["claim"]
    [d, format("%.2f%%", i["aa"] * 100)]
  end
  base = ir["L"] || ir["H2"]
  objs = [ob["L"] && (ob["L"]["base1"] == ob["L"]["base2"] ? ob["L"]["base"] : nil), ob["L"]&.fetch("candidate"), ob["H2"]&.fetch("candidate")]
  puts "| #{name} | #{level} | #{mode}#{flat ? "" : " (not JIT-flat)"} | #{num.(base["base"])} | #{cells.join(" | ")} | #{objs.map(&obj).join(" / ")} |"
end
