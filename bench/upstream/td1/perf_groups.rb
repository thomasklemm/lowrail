# frozen_string_literal: true

# Groups a TD1 perf profile's flat symbols (no call chains: the Ruby build has no
# frame pointers) into the rows of request-time-division.md, and lists every
# symbol at or over 1% with its group.
#
#   ruby perf_groups.rb RUN_DIR...   (perf.data, or the archive's perf-dso.txt and perf-sym.txt)
GROUPS = {
  "vm_exec_core (interpreter loop)" => /\A(vm_exec_core|ruby_debug_vm_exec)\z/,
  "ZJIT frame materialization and exits" => /\A(zjit_frame_write_stack.*|zjit_materialize_frames|ZJIT: materialize_exit trampoline)\z/,
  "generic sends and method lookup" => /\A(rb_vm_opt_send_without_block|vm_lookup_cc|rb_managed_id_table_lookup|callable_method_entry_or_negative|rb_id_table_lookup)\z/,
  "malloc and free" => /\A(_int_malloc|__malloc_usable_size|malloc|malloc_consolidate|unlink_chunk.*|_int_free.*|free|cfree.*|realloc|_int_realloc)\z/,
  "GC (gc_*)" => /\Agc_/,
  "Onigmo regexps" => /\A(match_at|onig_.*|forward_search.*)\z/,
}.freeze

def rows(run, sort)
  if File.exist?("#{run}/perf.data")
    return `perf report -i #{run}/perf.data --no-children -g none --sort #{sort} --stdio 2>/dev/null`.lines
      .filter_map { |l| l =~ /\A\s+([\d.]+)%\s+(?:\[[.k]\]\s+)?(.+?)\s*\z/ && [$2, $1.to_f] }
  end
  # The archive keeps text reports instead: perf-dso.txt (--sort dso) and
  # perf-sym.txt (--sort dso,sym), summed here by symbol.
  sums = Hash.new(0.0)
  File.foreach("#{run}/perf-#{sort}.txt") do |l|
    next unless (m = l.match(/\A\s+([\d.]+)%\s+(.+?)\s*\z/))
    sums[sort == "sym" ? m[2].sub(/\A.*?\[[.k]\]\s+/, "") : m[2]] += m[1].to_f
  end
  sums.sort_by { -_2 }
end

ARGV.each do |run|
  puts "## #{run}"
  dso = rows(run, "dso")
  puts "DSOs: " + dso.first(8).map { |n, p| format("%s %.1f%%", n.sub(/ tid \d+/, ""), p) }.join(", ")
  syms = rows(run, "sym")
  GROUPS.each { |g, re| printf("%-40s %5.1f%%\n", g, syms.sum { |n, p| n.match?(re) ? p : 0 }) }
  puts "Symbols at or over 1%:"
  syms.select { _2 >= 1.0 }.each { |n, p| printf("  %5.2f%%  %s  [%s]\n", p, n, GROUPS.find { _2.match?(n) }&.first || "-") }
end
