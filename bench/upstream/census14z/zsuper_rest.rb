# frozen_string_literal: true

# Objects per call of Arel::Collectors::SQLString.new's shape: `def initialize(*); super; end` into a parent
# initialize without parameters, against an explicit `super()` and a plain object. ARGV: N.
class P; def initialize = (@str = +""); end
class AnonRest < P; def initialize(*) = (super; @i = 1); end
class Explicit < P; def initialize(*) = (super(); @i = 1); end
class Plain; def initialize = (@i = 1); end
{ "zsuper (*)" => -> { AnonRest.new }, "super() (*)" => -> { Explicit.new }, "plain" => -> { Plain.new } }.each do |name, c|
  5000.times { c.call }
  n = Integer(ARGV[0] || 100_000)
  b = GC.stat(:total_allocated_objects); i = 0; while i < n; c.call; i += 1; end
  printf "%-14s %.2f objects/call\n", name, (GC.stat(:total_allocated_objects) - b).fdiv(n)
end
