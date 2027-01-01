# frozen_string_literal: true

# Reads profile.sh's samples. Each one is charged to the nearest compiled Ruby frame (its "site": method, line and
# instruction) and split by what the site was running: its own machine code, call machinery, allocation, GC or a C method.
#   ruby sites.rb DIR REDUCED.json          reduce every DIR/APP.{json,script.zst}
# Every workload weighs the same inside an app, and every app the same overall.
require "json"
require "rbconfig"

DISPATCH = /\A(vm_|rb_vm_|rb_call|call_cfunc|invoke_|rb_funcall|rb_iterate|rb_yield|search_method|rb_managed_id_table|rb_id_table|managed_id_table|id_table|rb_method|callable_method|method_entry|rb_callable|rb_block_call|rb_lambda_call|rb_ec_|jit_exec|rb_obj_call_init|rb_class_new_instance|rb_class_of|rb_current_|rb_find_|rb_check_funcall|check_funcall|check_cfp|rb_vm|gccct|CC_|cc_|ccs_|rb_search|raise_|send_internal|rb_send|argument_|setup_|args_|ignore_|fill_keyword|rb_iseq_|rb_callee|refine|rb_mod_method|rb_obj_respond|obj_respond|basic_obj_respond|vm_respond|rb_proc_call|rb_obj_is_proc|rb_block_|rb_sym_to_proc|rb_simple_iseq|rb_ivar|rb_shape|shape_|rb_obj_shape|rb_attr)/
ALLOC = /newobj|class_allocate|class_alloc|_s_alloc|str_alloc|ary_alloc|hash_alloc|rb_gc_obj_slot|heap_cache|size_pool|ractor_cache|rb_wb_|rb_gc_size|rb_gc_new/
GC_ROOT = /garbage_collect|gc_start|gc_sweep|gc_continue|gc_marks|heap_prepare|heap_next_free_page|gc_enter|gc_step|postponed_job/
GENERIC = /\Arb_vm_(opt_send_without_block|send|invokeblock|invokesuper|sendforward|invokesuperforward)\z/

def reduce(dir, app)
  run = JSON.parse(File.read("#{dir}/#{app}.json"))
  windows = run["windows"]
  rows = Array.new(windows.size) { Hash.new(0) }
  callers = Array.new(windows.size) { Hash.new(0) }
  inclusive = Array.new(windows.size) { Hash.new(0) }
  methods = Hash.new { |h, name| h[name] = name.split(" | ", 2).first }
  totals = Array.new(windows.size, 0)
  ranges = IO.popen(["zstd", "-dcqf", "#{dir}/#{app}.map.zst"], &:readlines).filter_map do |line|
    from, size, name = line.chomp.split(" ", 3)
    from = from.hex
    [from, from + size.hex, name] if size != "0"
  end.sort_by(&:first)
  region = ranges.first[0]..(ranges.last[1] + (1 << 20))
  resolve = lambda do |ip|
    i = ranges.bsearch_index { _1[0] > ip } || ranges.size
    from, to, name = ranges[i - 1]
    i.positive? && ip < to ? name : "[JIT] (outlined)"
  end
  stack = []
  window = nil
  frame = Hash.new do |h, text|
    ip = text[/\h+/].hex
    h[text] = if region.cover?(ip) then [resolve.(ip - 1), "jit"]
    elsif (m = text.match(/\A\s*\h+ (.*) \(([^()]*(?:\([^()]*\))?[^()]*)\)\z/))
      [m[1].sub(/\+0x\h+\z/, "").sub(/\.(?:lto_priv|constprop|isra|part|cold).*\z/, ""), m[2]]
    end
  end
  flush = lambda do
    next if stack.empty? || window.nil?
    totals[window] += 1
    jit = stack.index { |_, dso| dso == "jit" }
    native = jit ? stack[0...jit] : stack
    site = jit ? stack[jit][0].delete_prefix("[JIT] ") : "(no compiled frame)"
    entry = native.last&.first
    leaf = native.first&.first
    kind = if native.empty? then "code"
    elsif native.any? { |s, _| s.match?(GC_ROOT) } then "gc"
    elsif native.any? { |s, _| s == "vm_exec_core" } then "interp"
    elsif native.first(3).any? { |s, _| s.match?(ALLOC) } then "alloc"
    elsif leaf.match?(DISPATCH) then "dispatch"
    else "c"
    end
    rows[window][[site, kind, entry.to_s]] += 1
    frames = stack.filter_map { |name, dso| methods[name] if dso == "jit" }
    callers[window][[site, stack[jit + 1..].find { |_, d| d == "jit" }[0].delete_prefix("[JIT] ")]] += 1 if frames.size > 1
    frames.uniq.each { |name| inclusive[window][name] += 1 }
  end
  IO.popen(["zstd", "-dcqf", "#{dir}/#{app}.script.zst"]) do |io|
    io.each_line(chomp: true) do |line|
      if line.empty?
        flush.call
        stack = []
        window = nil
      elsif line.start_with?("\t")
        found = stack.empty? && region.cover?(ip = line[/\h+/].hex) ? [resolve.(ip), "jit"] : frame[line]
        stack << found if found
      else
        time = line[/(\d+\.\d+):\s*\z/, 1].to_f * 1e9
        window = windows.index { time.between?(_1["started"], _1["finished"]) }
      end
    end
  end
  flush.call
  { app:, ruby: run["ruby"], rails: run["rails"], settled: run["settled"],
    windows: windows.each_with_index.map do |w, i|
      { name: w["name"], kind: w["kind"], count: w["count"], ms: (w["finished"] - w["started"]) / 1e6 / w["count"], objects: w["objects"],
        blocks: w["stats"]["compiled_block_count"].to_f, samples: totals[i], rows: rows[i].map { |k, n| [*k, n] }, callers: callers[i].map { |k, n| [*k, n] },
        inclusive: inclusive[i].to_a }
    end }
end

if $PROGRAM_NAME == __FILE__
dir, out = ARGV
apps = Dir["#{dir}/*.script.zst"].map { File.basename(_1, ".script.zst") }.sort
threads = apps.map { |app| Thread.new { IO.popen([RbConfig.ruby, "-r", "#{__dir__}/sites.rb", "-e", "print JSON.generate(reduce(*ARGV))", dir, app], &:read) } }
File.write(out, "[#{threads.map(&:value).join(",\n")}]\n")
end
