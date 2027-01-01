# frozen_string_literal: true

# Where the README calls spend objects and time on one i18n tree:
#   I18N_LIB=DIR/lib ruby [--yjit] where.rb sites|calls|cpu
# sites: allocation sites per call; calls: Ruby and C method calls per call; cpu: stackprof self time by frame.
require_relative "setup"
require "objspace"
require "json"
require "tempfile"
mode = ARGV.fetch(0)
require "stackprof" if mode == "cpu"
short = ->(path) { path.to_s.sub(%r{\A.*/(lib|gems)/}, "") }
puts RUBY_DESCRIPTION
README_CALLS.each do |name, call|
  3000.times { call.call }
  puts "== #{name}"
  case mode
  when "sites"
    n = 1000
    GC.start
    GC.disable
    generation = GC.count
    ObjectSpace.trace_object_allocations_start
    n.times { call.call }
    ObjectSpace.trace_object_allocations_stop
    # A dump, because each_object leaves out internal objects (imemo) that GC.stat counts.
    tally = Hash.new(0)
    io = Tempfile.create("heap")
    ObjectSpace.dump_all(output: io, since: generation)
    ObjectSpace.trace_object_allocations_clear
    GC.enable
    io.rewind
    io.each_line do |line|
      o = JSON.parse(line)
      next unless o["address"] && o["file"]
      tally["#{short.(o["file"])}:#{o["line"]} #{[o["type"], o["imemo_type"]].compact.join("/")}"] += 1
    end
    File.unlink(io.path)
    kept = tally.select { |_, c| c >= n / 2 }
    printf("  %5.1f  all sites\n", kept.values.sum.fdiv(n))
    kept.sort_by { |k, c| [-c, k] }.each { |site, c| printf("  %5.1f  %s\n", c.fdiv(n), site) }
  when "calls"
    tally = Hash.new(0)
    TracePoint.new(:call, :c_call) { |t| tally["#{t.defined_class.inspect.delete_prefix("#<Class:").delete_suffix(">")}##{t.method_id}"] += 1 }.enable { call.call }
    puts "  #{tally.values.sum} calls"
    tally.sort_by { |k, c| [-c, k] }.first(22).each { |m, c| printf("  %3d  %s\n", c, m) }
  when "cpu"
    profile = StackProf.run(mode: :cpu, interval: 100) { 400_000.times { call.call } }
    total = profile[:samples].to_f
    puts "  #{profile[:samples]} samples, GC #{(100 * profile[:gc_samples] / total).round(1)}%"
    profile[:frames].values.sort_by { |f| -f[:samples] }.first(18).each do |f|
      printf("  %5.1f%% self %5.1f%% total  %s\n", 100 * f[:samples] / total, 100 * f[:total_samples] / total, f[:name])
    end
  end
end
