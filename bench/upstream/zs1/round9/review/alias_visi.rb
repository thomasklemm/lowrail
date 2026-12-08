# Same-definition alias with a visibility change: rb_clear_method_cache clones
# the entry on master too, so rb_add_alias's owner/defined_class write lands on
# a stale entry without the re-lookup.
class A; def m = :a_m; def n = :a_n; end
class B < A; end
class C < B; end
B.define_method(:n, A.instance_method(:m))
B.send(:private, :n)
3.times { C.new.send(:n) }
before = B.instance_method(:n)
p [:before, before.owner, before.super_method&.owner, B.private_method_defined?(:n)]
B.alias_method :n, :m
after = B.instance_method(:n)
p [:after, after.owner, after.super_method&.owner, B.public_method_defined?(:n), C.new.n]
