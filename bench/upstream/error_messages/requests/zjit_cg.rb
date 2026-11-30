# frozen_string_literal: true

# ZJIT Ir per invalid-form request on Ruby master, from script/census run --callgrind with --only one workload per app
# (run_zjit_cg_mix.sh beside this file; its windows covered the whole workload mix, because --callgrind ignores --only, and every window failed the JIT-flat gate, so it is not counted). Same method as census14z/cg_table.rb: the measured window minus the empty window
# (dump 1), over the window's operations; "steady" leaves out the inclusive Ir of the compile, profiling and
# invalidation entry points, "total" keeps it. A/A is |base - base2| / mean.
#   ruby zjit_cg.rb CENSUS_OUT BASE AA CANDIDATE
require "json"

COMPILE_ROOTS = /:(rb_zjit_compile_iseq|zjit::codegen::function_stub_hit|rb_zjit_profile_insn|rb_zjit_invalidate_\w+|rb_yjit_compile_iseq|yjit::core::(?:branch|entry)_stub_hit|rb_yjit_invalidate_\w+) \[/
def steady_ir(path)
  out = IO.popen(["callgrind_annotate", "--inclusive=yes", "--threshold=100", "--auto=no", path], &:read)
  total = out[/^\s*([\d,]+) \(100\.0%\)\s+PROGRAM TOTALS/, 1].delete(",").to_f
  total - out.each_line.sum { |line| line.match?(COMPILE_ROOTS) ? line[/\A\s*([\d,]+)/, 1].delete(",").to_f : 0 }
end

def total_ir(path) = File.foreach(path).grep(/\Atotals: /).first.split.last.to_f

out, *labels = ARGV
ir = Hash.new { |h, k| h[k] = {} }
labels.each do |label|
  Dir[File.join(out, label, "*-zjit.json")].sort.each do |json|
    d = JSON.parse(File.read(json))
    used = d["attempts"].last
    dump = ->(n) { Dir[json.sub(/\.json\z/, ".cg.#{d["pid"]}.#{n}")].first }
    ir[d["app"]][label] = { steady: (steady_ir(dump.(used["dump"])) - steady_ir(dump.(1))) / d["ops"],
      total: (total_ir(dump.(used["dump"])) - total_ir(dump.(1))) / d["ops"], gate: used["gate"], ops: d["ops"] }
  end
end
base, aa, cand = labels
puts "| app | base M Ir | A/A base2 | candidate | change steady | change total (with compile) | gates |"
puts "| --- | ---: | ---: | ---: | ---: | ---: | --- |"
ir.sort.each do |app, r|
  b, b2, c = r.values_at(base, aa, cand)
  m = (b[:steady] + b2[:steady]) / 2
  mt = (b[:total] + b2[:total]) / 2
  puts format("| %s | %.3f | %+.2f%% | %.3f | %+.2f%% | %+.2f%% | %s |", app, b[:steady] / 1e6, 100 * (b2[:steady] - b[:steady]) / m,
    c[:steady] / 1e6, 100 * (c[:steady] / m - 1), 100 * (c[:total] / mt - 1), [b, b2, c].map { _1[:gate] }.join(" "))
end
File.write(File.join(__dir__, "zjit-cg.json"), JSON.pretty_generate(ir) + "\n")
