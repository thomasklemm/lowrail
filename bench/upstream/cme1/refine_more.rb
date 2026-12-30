# 1. attr_reader with @foo = 42, refine in c_call
klass = Class.new { attr_reader :foo; def initialize; @foo = 42; end }
mod = Module.new
obj = klass.new
trace = TracePoint.new(:c_call) do |tp|
  next unless tp.callee_id == :foo
  tp.disable
  mod.module_eval { refine(klass) { def foo = :refined } }
end
p attr_reader_refine: trace.enable { obj.foo }

# 2. cfunc with refine in to_hash
klass2 = Class.new { define_method(:foo, Kernel.instance_method(:object_id)) }
mod2 = Module.new
kw = Object.new
kw.define_singleton_method(:to_hash) do
  mod2.module_eval { refine(klass2) { def foo = :refined } }
  {}
end
p cfunc_refine: (klass2.new.foo(**kw) rescue $!)
