# Remove a method while its arguments are set up, collect, then refill the freed slots with live objects
Warning[:strict_unused_block] = true
KEEP = []
def refill(kind)
  GC.start; GC.start
  case kind
  when "obj" then 300_000.times { KEEP << Object.new }
  when "ary" then 300_000.times { |i| KEEP << [i, i, i] }
  when "str" then 300_000.times { |i| KEEP << "x#{i}" }
  when "flo" then 300_000.times { |i| KEEP << (i + 0.1) * 1e300 }
  when "mix" then 100_000.times { |i| KEEP << Object.new << [i, i, i] << "x#{i}" << "y#{i}" * 5 << { a: i } }
  end
end
def deep(n, &b) = n.zero? ? b.call : deep(n - 1, &b)
sub, mode, kind = ARGV
base = Class.new { def foo(x, a: 1) = [x, a, __method__] }
child = Class.new(base) if sub == "sub"
obj = base.new
call = mode == "warn" ? ->(o) { o.foo(42) { } } : ->(o, k = nil) { o.foo(42, **(k || {})) }
hit = false
zap = -> { hit = true; base.remove_method(:foo); deep(200) { refill(kind) } }
if mode == "warn"
  obj.foo(1)
  Warning.define_singleton_method(:warn) { |m, **| zap.() if !hit && m.include?("block") }
  r = call.(obj)
else
  k = Object.new
  k.define_singleton_method(:to_hash) { zap.(); { a: 99 } }
  3.times { call.(obj) }
  r = call.(obj, k)
end
puts "hit=#{hit} #{r.inspect}"
