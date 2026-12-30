klass = Class.new { def foo(x) = [:orig, x] }
mod = Module.new
kw = Object.new
kw.define_singleton_method(:to_hash) do
  mod.module_eval { refine(klass) { def foo(x) = [:refined, x] } }
  GC.start
  {}
end
p klass.new.foo(1, **kw)
