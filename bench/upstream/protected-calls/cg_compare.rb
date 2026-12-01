# frozen_string_literal: true

# Whole-request Ir per operation, base master-fb69fe293b against proto- and proto2-fb69fe293b (and h9 ZJIT), from pipeline.sh's
# lanes (census14z/lane.sh cg): OUT/cg-RUBY/APP/census/c14cg-{a,b}/APP-MODE.json. Steady Ir as census14z/cg_table.rb
# (compile, profiling and invalidation entry points left out). A/A is |a - b| / mean of one Ruby's twins.
#   ruby cg_compare.rb OUT > cg-table.md   (also writes OUT/cg-compare.json)
require "json"

COMPILE_ROOTS = /:(rb_zjit_compile_iseq|zjit::codegen::function_stub_hit|rb_zjit_profile_insn|rb_zjit_invalidate_\w+|rb_yjit_compile_iseq|yjit::core::(?:branch|entry)_stub_hit|rb_yjit_invalidate_\w+) \[/
def steady_ir(path)
  out = IO.popen(["callgrind_annotate", "--inclusive=yes", "--threshold=100", "--auto=no", path], &:read)
  total = out[/^\s*([\d,]+) \(100\.0%\)\s+PROGRAM TOTALS/, 1].delete(",").to_f
  total - out.each_line.sum { |line| line.match?(COMPILE_ROOTS) ? line[/\A\s*([\d,]+)/, 1].delete(",").to_f : 0 }
end

# glibc allocator internals (self Ir in libc): malloc_consolidate and friends move by tens of thousands of Ir per
# operation between twins of one build, with the heap's free-chunk state, so a second measure leaves them out.
LIBC_ALLOC = /\A(malloc_consolidate|unlink_chunk.*|_int_malloc|_int_free.*|_int_realloc|sysmalloc|malloc|free|cfree|realloc|calloc|__libc_\w+|tcache_\w+|malloc_trim|systrim|alloc_perturb|__malloc_\w+)\z/
def alloc_ir(path)
  IO.popen(["callgrind_annotate", "--threshold=100", "--auto=no", path], &:read).each_line.sum do |l|
    next 0 unless l.chomp =~ /\A\s*([\d,]+) \([^)]*\)\s+(?:\S+:)?(\S+) \[(\S*libc\.so[^\]]*)\]\z/
    ir, fn = $1.delete(",").to_f, $2
    fn.match?(LIBC_ALLOC) ? ir : 0
  end
end

def total_ir(path) = File.foreach(path).grep(/\Atotals: /).first.split.last.to_f

out = ARGV.fetch(0)
rows = Hash.new { |h, k| h[k] = {} }
Dir[File.join(out, "cg-*/*/census/c14cg-?/*-{interpreter,yjit,zjit}.json")].sort.each do |json|
  d = JSON.parse(File.read(json))
  ruby = json[%r{/cg-(\w+)/}, 1]
  twin = json[%r{c14cg-(.)/}, 1]
  mode = File.basename(json, ".json").delete_prefix("#{d["app"]}-")
  used = d["attempts"].last
  dump = ->(n) { Dir[json.sub(/\.json\z/, ".cg.#{d["pid"]}.#{n}")].first }
  m1, e1 = dump.(used["dump"]), dump.(1)
  st = (steady_ir(m1) - steady_ir(e1)) / d["ops"]
  rows[d["app"]][[ruby, mode, twin]] = { steady: st, noalloc: st - (alloc_ir(m1) - alloc_ir(e1)) / d["ops"],
    total: (total_ir(dump.(used["dump"])) - total_ir(dump.(1))) / d["ops"], gate: used["gate"], ops: d["ops"] }
end

$k = :steady
mean = ->(r, ruby, mode) { xs = %w[a b].filter_map { r[[ruby, mode, _1]]&.fetch($k) }; xs.size == 2 ? xs.sum / 2 : nil }
aa = ->(r, ruby, mode) { m = mean.(r, ruby, mode); m ? format("%.2f%%", 100 * (r[[ruby, mode, "a"]][$k] - r[[ruby, mode, "b"]][$k]).abs / m) : "–" }
cell = ->(r, ruby, mode) { %w[a b].map { r[[ruby, mode, _1]] ? format("%.3f", r[[ruby, mode, _1]][$k] / 1e6) : "–" }.join(" / ") }
ratio = ->(a, b) { a && b ? format("%+.2f%%", 100 * (a / b - 1)) : "–" }
[[:steady, "steady Ir"], [:noalloc, "steady Ir without glibc allocator internals"]].product(%w[interpreter zjit yjit]).each do |(k, title), mode|
  $k = k
  h9 = mode == "zjit"
  puts "", "## #{mode}, #{title}", "",
    "| app | master M Ir a / b | A/A master | proto a / b | A/A | **proto/master** | proto2 a / b | A/A | **proto2/master** |#{" h9 a / b | A/A | h9/master |" if h9}",
    "| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |#{" ---: | ---: | ---: |" if h9}"
  rows.sort.each do |app, r|
    m = mean.(r, "master", mode)
    line = "| #{app} | #{cell.(r, "master", mode)} | #{aa.(r, "master", mode)} |"
    %w[proto proto2].each { |x| line += " #{cell.(r, x, mode)} | #{aa.(r, x, mode)} | **#{ratio.(mean.(r, x, mode), m)}** |" }
    line += " #{cell.(r, "h9", mode)} | #{aa.(r, "h9", mode)} | #{ratio.(mean.(r, "h9", mode), m)} |" if h9
    puts line
  end
end
File.write(File.join(out, "cg-compare.json"), JSON.pretty_generate(rows.transform_values { |r| r.transform_keys { _1.join("-") } }) + "\n")
