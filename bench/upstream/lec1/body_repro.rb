class P; def m = [:p]; end
class A < P; def m = [:a, *super]; end
class B < A; end
class C < B; end
B.define_method(:n, A.instance_method(:m))
B.send(:private, :n)
C.new.send(:n)
B.alias_method :n, :m
p B.new.n # => [:a, :a, :p], expected [:a, :p]
