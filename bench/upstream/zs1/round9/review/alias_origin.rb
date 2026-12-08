# Origin class (prepended module) + subclass: m_tbl lives in the origin ICLASS
module P; end
class A; def m = :a_m; def n = :a_n; end
class B < A; prepend P; end
class C < B; end
B.define_method(:n, A.instance_method(:m))
B.send(:private, :n)
3.times { C.new.send(:n) }
B.alias_method :n, :m
after = B.instance_method(:n)
p [:origin_after, after.owner, after.super_method&.owner, B.public_method_defined?(:n), C.new.n]
# basic method on a class with origin
50.times { Object == Object }
Module.prepend(Module.new)
Module.class_eval { alias_method :==, :equal? }
p [:origin_mod_eq_super, Module.instance_method(:==).super_method, Object == Object]
