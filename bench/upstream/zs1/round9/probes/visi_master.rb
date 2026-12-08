# Same-definition re-add with a visibility change in a class with subclasses (master's existing clear path).
class A; def foo = 1; def bar = 2; end
class B < A; end
B.new.foo; B.new.bar
class A
  private
  define_method(:foo, A.instance_method(:foo))
end
class A
  alias_method :bar, :bar
end
m = A.instance_method(:foo) rescue $!
p [A.private_method_defined?(:foo), A.instance_method(:bar).owner, (B.new.foo rescue $!.class), A.instance_method(:foo).owner, A.instance_method(:foo).super_method&.owner]
