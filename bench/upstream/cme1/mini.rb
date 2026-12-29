klass = Class.new { define_method(:foo, Kernel.instance_method(:object_id)) }
kw = Object.new
kw.define_singleton_method(:to_hash) do
  klass.remove_method(:foo)
  GC.start
  Array.new(100_000) { Object.new }
  {}
end
klass.new.foo(**kw)
