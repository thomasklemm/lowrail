class A; def foo = 1; end
class B < A; end
50.times { B.new.foo }
A.class_eval { private; define_method(:foo, A.instance_method(:foo)) }
p [A.private_method_defined?(:foo), A.instance_method(:foo).owner, (B.new.foo rescue $!.class)]
A.class_eval { public; define_method(:foo, A.instance_method(:foo)) }
p [A.public_method_defined?(:foo), (B.new.foo rescue $!.class)]
