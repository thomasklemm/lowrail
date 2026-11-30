# frozen_string_literal: true

# Ir per operation from lane.sh cg (docs/upstream/zjit-census-14.md), interpreter, YJIT and ZJIT on one build.
#   ruby cg_table.rb OUT
# OUT/APP/census/c14cg-{a,b}/APP-MODE.json and their dumps. Ir per operation is the measured window minus the empty
# window (dump 1) over the window's operations; "steady" leaves out the inclusive Ir of the compile, profiling and
# invalidation entry points (zjit-gap-2/census_cg_table.rb's COMPILE_ROOTS), "total" keeps it. A/A is |a - b| / mean.
require "json"

COMPILE_ROOTS = /:(rb_zjit_compile_iseq|zjit::codegen::function_stub_hit|rb_zjit_profile_insn|rb_zjit_invalidate_\w+|rb_yjit_compile_iseq|yjit::core::(?:branch|entry)_stub_hit|rb_yjit_invalidate_\w+) \[/
def steady_ir(path)
  out = IO.popen(["callgrind_annotate", "--inclusive=yes", "--threshold=100", "--auto=no", path], &:read)
  total = out[/^\s*([\d,]+) \(100\.0%\)\s+PROGRAM TOTALS/, 1].delete(",").to_f
  total - out.each_line.sum { |line| line.match?(COMPILE_ROOTS) ? line[/\A\s*([\d,]+)/, 1].delete(",").to_f : 0 }
end

def total_ir(path) = File.foreach(path).grep(/\Atotals: /).first.split.last.to_f

out = ARGV.fetch(0)
rows = {}
Dir[File.join(out, "*/census/c14cg-?/*-{interpreter,yjit,zjit}.json")].sort.each do |json|
  d = JSON.parse(File.read(json))
  twin = json[%r{c14cg-(.)/}, 1]
  mode = File.basename(json, ".json").delete_prefix("#{d["app"]}-")
  used = d["attempts"].last
  dump = ->(n) { Dir[json.sub(/\.json\z/, ".cg.#{d["pid"]}.#{n}")].first }
  (rows[d["app"]] ||= {})[[mode, twin]] = { steady: (steady_ir(dump.(used["dump"])) - steady_ir(dump.(1))) / d["ops"],
    total: (total_ir(dump.(used["dump"])) - total_ir(dump.(1))) / d["ops"], gate: used["gate"], ops: d["ops"] }
end

mean = ->(r, mode, k = :steady) { xs = %w[a b].filter_map { r[[mode, _1]]&.fetch(k) }; xs.size == 2 ? xs.sum / 2 : nil }
aa = ->(r, mode) { m = mean.(r, mode); m ? format("%.2f%%", 100 * (r[[mode, "a"]][:steady] - r[[mode, "b"]][:steady]).abs / m) : "–" }
ratio = ->(a, b) { a && b ? format("%+.1f%%", 100 * (a / b - 1)) : "–" }
puts "| app | interp M Ir a / b | YJIT a / b | ZJIT a / b | A/A interp, YJIT, ZJIT | **ZJIT/YJIT** | **ZJIT/interp** | YJIT/interp | ZJIT/YJIT total (with compile) | gates (YJIT a b, ZJIT a b) |"
puts "| --- | ---: | ---: | ---: | --- | ---: | ---: | ---: | ---: | --- |"
json = {}
rows.sort.each do |app, r|
  cell = ->(mode) { %w[a b].map { r[[mode, _1]] ? format("%.3f", r[[mode, _1]][:steady] / 1e6) : "–" }.join(" / ") }
  i, y, z = %w[interpreter yjit zjit].map { mean.(r, _1) }
  gates = %w[yjit zjit].map { |m| %w[a b].map { r[[m, _1]]&.fetch(:gate) || "–" }.join(" ") }.join(", ")
  puts "| #{app} | #{cell.("interpreter")} | #{cell.("yjit")} | #{cell.("zjit")} | #{%w[interpreter yjit zjit].map { aa.(r, _1) }.join(", ")} | " \
    "**#{ratio.(z, y)}** | **#{ratio.(z, i)}** | #{ratio.(y, i)} | #{ratio.(mean.(r, "zjit", :total), mean.(r, "yjit", :total))} | #{gates} |"
  json[app] = r.transform_keys { _1.join("-") }
end
File.write(File.join(out, "cg-table.json"), JSON.pretty_generate(json) + "\n")
