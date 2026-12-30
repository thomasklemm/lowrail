# Ordinary calls through every call handler CME1 touches, none removing a method, plus a ** argument that is not a Hash.
# Shapes that set no fast path (splats, ** arguments, a non-iseq bmethod) run the changed handler on every call.
class Target
  attr_accessor :ivar
  def initialize = @ivar = 1
  def simple(a) = a
  def opt(a, b = 2) = a
  def kw(a, k: 1) = k
  define_method(:sym, &:itself)
  define_method(:blk) { |a| a }
end

Pair = Struct.new(:a, :b)

obj = Target.new
pair = Pair.new(1, 2)
args = [1]
kwargs = { k: 3 }
empty = {}
kwobj = Object.new.tap { |o| def o.to_hash = { k: 3 } }
ary = [3, 1, 2]

UpstreamBench.report("iseq simple") { obj.simple(1) }
UpstreamBench.report("iseq optional") { obj.opt(1) }
UpstreamBench.report("iseq keyword") { obj.kw(1, k: 2) }
UpstreamBench.report("iseq splat") { obj.simple(*args) }
UpstreamBench.report("iseq kw splat") { obj.kw(1, **kwargs) }
UpstreamBench.report("cfunc") { ary.size }
UpstreamBench.report("cfunc splat") { ary.max(*args) }
UpstreamBench.report("cfunc kw splat") { ary.first(**empty) }
UpstreamBench.report("bmethod block") { obj.blk(1) }
UpstreamBench.report("bmethod symbol") { obj.sym(1) }
UpstreamBench.report("attr_reader") { obj.ivar }
UpstreamBench.report("attr_writer") { obj.ivar = 1 }
UpstreamBench.report("Struct reader") { pair.a }
UpstreamBench.report("Struct writer") { pair.b = 2 }
UpstreamBench.report("attr_reader splat") { obj.ivar(*[]) }
UpstreamBench.report("Struct writer splat") { pair.send(:b=, *args) }
UpstreamBench.report("iseq kw splat to_hash") { obj.kw(1, **kwobj) }
