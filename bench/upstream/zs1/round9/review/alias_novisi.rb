# Same as alias_visi.rb but no visibility change (no cache clear on master)
class A; def m = :a_m; def n = :a_n; end
class B < A; end
class C < B; end
B.define_method(:n, A.instance_method(:m))
3.times { C.new.send(:n) }
B.alias_method :n, :m
after = B.instance_method(:n)
p [:after, after.owner, after.super_method&.owner, C.new.n]
