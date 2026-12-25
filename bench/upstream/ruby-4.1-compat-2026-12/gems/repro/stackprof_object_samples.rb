# stackprof :object mode around two Object.new calls: Ruby 4.0 records 4 samples,
# 4.1 records 3. Prints each sampled allocation's class via ObjectSpace tracing.
#   usage: ruby -I<stackprof lib> stackprof_object_samples.rb
require "stackprof"
require "objspace"
profile = StackProf.run(mode: :object) do
  Object.new
  Object.new
end
puts "#{RUBY_DESCRIPTION[0, 50]}: samples=#{profile[:samples]}"
ObjectSpace.trace_object_allocations do
  StackProf.run(mode: :object) do
    Object.new
    Object.new
  end
end
seen = []
ObjectSpace.trace_object_allocations_start
before = GC.stat(:total_allocated_objects)
StackProf.run(mode: :object) { Object.new; Object.new }
after = GC.stat(:total_allocated_objects)
puts "total_allocated_objects delta around run: #{after - before}"
