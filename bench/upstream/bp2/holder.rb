Warning[:strict_unused_block] = true
def deep(n, &b) = n.zero? ? b.call : deep(n - 1, &b)
base = Class.new { def foo(x, a: 1) = [x, a, __method__] }
Class.new(base) if ARGV[0] == "sub"
obj = base.new
zap = -> { base.remove_method(:foo); deep(200) { GC.start; GC.start }; srand(1) }
if ARGV[1] == "warn"
  obj.foo(1)
  hit = false
  Warning.define_singleton_method(:warn) { |m, **| (hit = true; zap.()) if !hit && m.include?("block") }
  obj.foo(42) { }
else
  k = Object.new
  k.define_singleton_method(:to_hash) { zap.(); { a: 99 } }
  obj.foo(42, **k)
end
