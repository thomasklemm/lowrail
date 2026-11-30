# Where define_attribute_methods spends its time (casa): module_eval (code compile) vs the rest.
require "bundler/setup"
require_relative "/home/user/workspace/repo/bench/upstream/census/harness"
RailsCensus.boot(ARGV[0])
models = ActiveRecord::Base.descendants.reject(&:abstract_class?).select { (_1.table_exists? rescue false) }
stats = Hash.new(0)
mod = Module.new do
  def module_eval(*args, &blk)
    return super unless args.first.is_a?(String)
    t = Process.clock_gettime(Process::CLOCK_PROCESS_CPUTIME_ID); o = GC.stat(:total_allocated_objects)
    r = super
    $ev[:eval_ms] += (Process.clock_gettime(Process::CLOCK_PROCESS_CPUTIME_ID) - t) * 1000
    $ev[:eval_objects] += GC.stat(:total_allocated_objects) - o
    $ev[:eval_calls] += 1
    $ev[:eval_bytes] += args.first.bytesize
    $ev[:eval_lines] += args.first.count("\n")
    r
  end
end
$ev = stats
Module.prepend(mod)
GC.start
t = Process.clock_gettime(Process::CLOCK_PROCESS_CPUTIME_ID); o = GC.stat(:total_allocated_objects)
models.each { _1.send(:load_schema) }
schema = { schema_ms: ((Process.clock_gettime(Process::CLOCK_PROCESS_CPUTIME_ID) - t) * 1000).round(1), schema_objects: GC.stat(:total_allocated_objects) - o }
t2 = Process.clock_gettime(Process::CLOCK_PROCESS_CPUTIME_ID); o2 = GC.stat(:total_allocated_objects)
models.each { _1.send(:_default_attributes) rescue nil }
schema[:default_attributes_ms] = ((Process.clock_gettime(Process::CLOCK_PROCESS_CPUTIME_ID) - t2) * 1000).round(1)
schema[:default_attributes_objects] = GC.stat(:total_allocated_objects) - o2
GC.start
t = Process.clock_gettime(Process::CLOCK_PROCESS_CPUTIME_ID); o = GC.stat(:total_allocated_objects)
methods_before = 0
require "objspace"
GC.disable
ObjectSpace.trace_object_allocations_start if ENV["TRACE"]
models.each(&:define_attribute_methods)
ObjectSpace.trace_object_allocations_stop if ENV["TRACE"]
total_ms = (Process.clock_gettime(Process::CLOCK_PROCESS_CPUTIME_ID) - t) * 1000
methods = 0
attrs = models.sum { _1.attribute_names.size }
puts(schema.inspect)
puts({ models: models.size, attributes: attrs, generated_methods: methods - methods_before, total_ms: total_ms.round(1),
  objects: GC.stat(:total_allocated_objects) - o, **stats.transform_values { _1.is_a?(Float) ? _1.round(1) : _1 } }.inspect)

if ENV["TRACE"]
  h = Hash.new(0)
  ObjectSpace.each_object { |x| f = ObjectSpace.allocation_sourcefile(x) or next; h["#{f.sub(/.*\/bundler\/gems\/rails-\h+\//, "")}:#{ObjectSpace.allocation_sourceline(x)} #{ObjectSpace.allocation_class_path(x)}##{ObjectSpace.allocation_method_id(x)}"] += 1 }
  h.sort_by { -_2 }.first(30).each { |k, v| puts "#{v} #{k}" }
end
