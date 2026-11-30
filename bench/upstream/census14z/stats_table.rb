# frozen_string_literal: true

# ZJIT and YJIT counters per operation, census 14z (c14z1/c14z2 ZJIT --zjit-stats with traces, c14y1/c14y2 YJIT
# --yjit-stats), same build and windows (200 warmup operations per workload, then 20 each). Mean of the two runs.
#   ruby stats_table.rb CENSUS_OUT
require "json"
out = ARGV.fetch(0)
read = ->(label, mode) { Dir[File.join(out, label, "*-#{mode}.json")].to_h { |f| j = JSON.parse(File.read(f)); [j["app"], j] } }
z = %w[c14z1 c14z2].map { read.(_1, "zjit") }
y = %w[c14y1 c14y2].map { read.(_1, "yjit") }
m = ->(runs, app, key) { runs.map { _1.dig(app, "per_op", key).to_f }.sum / runs.size }
ysends = ->(app) { %w[c14y1 c14y2].each_index.map { |i| y[i][app]["per_op"].select { |k, _| k.match?(/\Asend_|\Ainvokesuper_|\Ainvokeblock_/) && !k.match?(/count|iseq|cfunc|attrset|ivar|bmethod|optimized|struct|zsuper_method\z/) } }.first }
puts "| app | ZJIT dynamic sends/op | YJIT fallback sends/op (`num_send_dynamic`) | ZJIT side exits/op | YJIT side exits/op | ZJIT generic ivar reads/op | ZJIT ISEQs/op | code region MB | OOM |"
puts "| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |"
z[0].keys.sort.each do |app|
  ys = m.(y, app, "num_send_dynamic")
  gi = z[0][app]["per_op"].keys.grep(/\Agetivar_fallback_/).sum { m.(z, app, _1) }
  oom = z.sum { _1.dig(app, "totals", "compile_error_out_of_memory").to_i }
  puts "| #{app} | #{m.(z, app, "dynamic_send_count").round} | #{ys.round} | #{m.(z, app, "side_exit_count").round} | #{m.(y, app, "side_exit_count").round} | #{gi.round} | #{format("%.2f", m.(z, app, "compiled_iseq_count"))} | #{(z[0][app]["totals"]["code_region_bytes"].to_f / 1e6).round} | #{oom} |"
end
