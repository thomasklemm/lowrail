# Refined method entry in the class: same-def alias onto it
class A; def m = :a_m; def n = :a_n; end
class B < A; end
class C < B; end
B.define_method(:n, A.instance_method(:m))
B.send(:private, :n)
module R; refine(B) { def n = :refined }; end
3.times { C.new.send(:n) }
B.alias_method :n, :m
after = B.instance_method(:n)
p [:refine_after, after.owner, after.super_method&.owner, C.new.n]
using R
p [:refined_call, C.new.n]
