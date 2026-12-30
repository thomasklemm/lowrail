Warning[:strict_unused_block] = true
klass = Class.new { def foo(x) = [:orig, x] }
mod = Module.new
caller_mod = Module.new do
  using mod
  define_singleton_method(:call_foo) { |o, x| o.foo(x) {} }
end
obj = klass.new
armed = true
Warning.define_singleton_method(:warn) do |*|
  if armed
    armed = false
    mod.module_eval { refine(klass) { def foo(x) = [:refined, x] } }
    GC.start
  end
end
p first: caller_mod.call_foo(obj, 1)
p second: caller_mod.call_foo(obj, 2)
