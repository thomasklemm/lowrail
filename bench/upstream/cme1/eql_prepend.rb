collect = -> { GC.start; Array.new(10_000) { Object.new } }
klass = Class.new { def foo(a: 1, **rest) = [a, rest.size] }
key = Object.new
key.define_singleton_method(:hash) { :a.hash }
Symbol.prepend(Module.new do
  def ==(other) = super
  define_method(:eql?) do |other|
    if other.equal?(key)
      klass.remove_method(:foo)
      collect.()
    end
    super(other)
  end
end)
p klass.new.foo(**{key => 1})
