# more.rb CASE : other routes into argument setup with the method removed
Warning[:strict_unused_block] = true
KEEP = []
def deep(n, &b) = n.zero? ? b.call : deep(n - 1, &b)
def churn = deep(50) { 2.times { GC.start; 20_000.times { |i| KEEP << Object.new << [i, i] } } }
def remover(c, h = {}) = Object.new.tap { |k| k.define_singleton_method(:to_hash) { c.send(:remove_method, :foo) if c.method_defined?(:foo, false) || c.private_method_defined?(:foo, false); churn; h } }
kind = ARGV[0]
r = case kind
when "send"     then c = Class.new { define_method(:foo, Kernel.instance_method(:object_id)) }; c.new.send(:foo, **remover(c)).class
when "protected" then c = Class.new { attr_reader :foo; protected :foo; def go(k) = self.foo(**k) }; o = c.new; def o.x; end; c.new.go(remover(c))
when "super"    then c = Class.new { define_method(:foo, Kernel.instance_method(:object_id)) }; d = Class.new(c) { def foo(k) = super(**k) }; d.new.foo(remover(c)).class
when "alias"    then c = Class.new { attr_reader :bar; alias_method :foo, :bar }; c.new.foo(**remover(c))
when "splatkw"  then c = Class.new { define_method(:foo, Array.instance_method(:max)) rescue define_method(:foo, Kernel.instance_method(:then)) }; a = []; c.new.foo(*a, **remover(c)).class
when "fwd"      then c = Class.new { def foo(*a, **k) = [a, k]; def go(...) = foo(...) }; c.new.go(1, **remover(c, { z: 1 }))
when "bmethod"  then c = Class.new { define_method(:foo) { |*a, **k| [a, k] } }; c.new.foo(1, **remover(c, { z: 1 }))
when "arity"    then c = Class.new { def foo(a) = a }; begin; c.new.foo(1, 2, **remover(c)); rescue ArgumentError => e; e.message; end
when "both"
  c = Class.new { def foo(*a, k: 0) = [a, k] }
  Warning.define_singleton_method(:warn) { |m, **| c.remove_method(:foo) if m.include?("block") && c.method_defined?(:foo, false); churn }
  c.new.foo(1, **remover(c, { k: 5 })) { }
end
p [kind, r]
