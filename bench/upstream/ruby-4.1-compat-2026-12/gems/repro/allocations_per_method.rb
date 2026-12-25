# Objects allocated by each method of ruby-prof's test Allocator, counted with
# GC.stat (no profiler). ruby-prof's MeasureAllocationsTest expects 20 in total.
class Allocator
  def make_arrays = 10.times { |i| Array.new }
  def make_hashes
    Hash.new; Hash.new; Hash.new; Hash.new; Hash.new
  end
  def make_strings
    a_string = 'a'
    b_string = a_string * 100
    String.new(b_string)
  end
end
a = Allocator.new
3.times { %i[make_arrays make_hashes make_strings].each { |m| a.public_send(m) } } # warm caches
res = %i[make_arrays make_hashes make_strings].to_h do |m|
  b = GC.stat(:total_allocated_objects); a.public_send(m); [m, GC.stat(:total_allocated_objects) - b - 0]
end
empty = (b = GC.stat(:total_allocated_objects); GC.stat(:total_allocated_objects) - b)
# Raw deltas include the GC.stat call itself (1 object on 4.0, 0 on 4.1).
puts "#{RUBY_DESCRIPTION[0, 50]}: #{res} (empty block #{empty})"
