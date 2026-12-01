# OO1 round 3: the part of a request's Ir spent in the method-dispatch functions a protected send goes through and a
# public one skips or replaces, per request, base against head (record; the interpreter and ZJIT's fallback call them,
# YJIT compiles the protected check inline instead).
#   ruby dispatch.rb OUT
# Needs the dumps (extract callgrind-dumps.tar.xz into OUT first). Self Ir of each function, inlined parts included.
require "json"

FUNCTIONS = %w[vm_call_method vm_call_method_each_type CALLER_SETUP_ARG vm_call_cfunc_other vm_call_cfunc
  vm_call_cfunc_with_frame vm_call_general rb_obj_is_kind_of class_search_ancestor].freeze
ANNOTATE = File.expand_path("~/w/valgrind-brk512/bin/callgrind_annotate")

def dispatch_ir(path)
  IO.popen([ANNOTATE, "--inclusive=no", "--threshold=100", "--auto=no", path], err: File::NULL, &:read).each_line.sum do |line|
    next 0 unless (m = line.match(/\A\s*([\d,]+) \([^)]*\)\s+\S*:(\w+)(?:'\d+)? \[/))
    FUNCTIONS.include?(m[2]) ? Integer(m[1].delete(",")) : 0
  end
end

out = ARGV.fetch(0)
puts "| Cell | Workload | dispatch Ir per request, base → head | saved | per protected call |"
puts "| --- | --- | ---: | ---: | ---: |"
calls = Dir[File.expand_path("../v2/counts/*.tsv", __dir__)].flat_map { |f| File.readlines(f).map { _1.split("\t") } }
  .to_h { |name, _reads, n| [name, Float(n)] }
Dir[File.join(out, "*-*-*/")].sort.each do |dir|
  runs = %w[base1 head1 head2 base2].to_h { [_1, JSON.parse(File.read(File.join(dir, "#{_1}.json")))] }
  runs["base1"]["results"].each_with_index do |r, i|
    per = runs.to_h do |run, d|
      x = d["results"][i]
      ir = %w[window_dump seam_dump].map { dispatch_ir(File.join(dir, "#{run}.cg.#{d["pid"]}.#{x[_1]}")) }
      [run, (ir[0] - ir[1]).fdiv(x["n"])]
    end
    b = (per["base1"] + per["base2"]) / 2
    h = (per["head1"] + per["head2"]) / 2
    n = calls["#{runs["base1"]["app"]} #{r["workload"]}"]
    puts "| #{File.basename(dir)} | `#{r["workload"]}` | #{b.round} → #{h.round} | #{(b - h).round} | #{n ? (b - h).fdiv(n).round(1) : "–"} |"
  end
end
