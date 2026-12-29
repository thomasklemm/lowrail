Warning[:strict_unused_block] = true
seen = []
Warning.define_singleton_method(:warn) { |m, **| seen << m[/may be ignored/] }
def foo(x) = x
def call_foo = foo(1) { }
3.times { call_foo }
c = Class.new { attr_writer :x; alias_method :foo, :x= }.new
k = Object.new; k.define_singleton_method(:to_hash) { { a: 1 } }
def call_w(o, k) = o.foo(**k)
3.times { call_w(c, { a: 0 }) }
p [seen.compact.size, call_w(c, k)]
