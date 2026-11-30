class A; def initialize(*) = (@i = 1); end
class B; def m(*) = 1; end
b = B.new
{ "A.new (initialize(*))" => -> { A.new }, "b.m (def m(*))" => -> { b.m } }.each do |name, c|
  5000.times { c.call }
  n = 100_000; x = GC.stat(:total_allocated_objects); i = 0; while i < n; c.call; i += 1; end
  printf "%-24s %.2f\n", name, (GC.stat(:total_allocated_objects) - x).fdiv(n)
end
