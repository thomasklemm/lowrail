# Aliasing a public method onto itself with private visibility via module_function-free path: Module#private with alias
class A; def foo = 1; end
class B < A; end
B.new.foo
A.class_eval { alias_method :foo, :foo; private :foo }
A.class_eval { public; alias_method :foo, :foo }
p [A.public_method_defined?(:foo), A.instance_method(:foo).owner, A.instance_method(:foo).super_method&.owner, B.new.foo]
