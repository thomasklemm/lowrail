# Each case runs a send with &:sym many times and prints what the interpreter would.
module R
  refine Integer do
    def zz = :refined
  end
end
class Integer
  def zz = :plain
end
N = 30
out = {}

# 1. define_method block under top-level using (lexical refinement inside a bmethod)
using R
class C1
  define_method(:m) { [1].map(&:zz) }
end
out[:bmethod_using] = N.times.map { C1.new.m }.uniq

# 2. bmethod body is a lambda created in a refined scope, defined elsewhere
module Mk
  def self.blk = proc { [1].map(&:zz) }
end
class C2; end
C2.define_method(:m, &Mk.blk)
out[:bmethod_from_proc] = N.times.map { C2.new.m }.uniq

# 3. nested block inside a bmethod
class C3
  define_method(:m) { [[1]].map { |a| a.map(&:zz) } }
end
out[:bmethod_nested_block] = N.times.map { C3.new.m }.uniq

# 4. bmethod calling an ISEQ callee with &:zz
def yield1 = yield(1)
class C4
  define_method(:m) { yield1(&:zz) }
end
out[:bmethod_iseq_callee] = N.times.map { C4.new.m }.uniq
p out
