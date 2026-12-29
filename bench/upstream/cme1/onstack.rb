# ruby onstack.rb VIA TARGET: calls through unmarkable on-stack call caches; to_hash (or Warning.warn) removes the method
# VIA: send | public_send | __send__ | mm (method_missing forwarding via super) | method_call | warn_send
# TARGET: cfunc | aset | rest
Warning[:strict_unused_block] = true
via, target = ARGV
KEEP = []
def deep(n, &b) = n.zero? ? b.call : deep(n - 1, &b)
def churn = deep(100) { 3.times { GC.start; 50_000.times { |i| KEEP << Object.new << [i, i] << "x#{i}" } } }
c = case target
when "cfunc" then Class.new { define_method(:foo, Kernel.instance_method(:object_id)) }
when "aset" then Struct.new(:bar) { alias_method :foo, :bar= }
when "rest" then Class.new { def foo(*a, **k) = [:rest, a, k] }
end
o = target == "aset" ? c.new(nil) : c.new
args = target == "aset" ? [] : []
hit = false
zap = -> { hit = true; c.send(:remove_method, :foo); churn }
kw = Object.new
kw.define_singleton_method(:to_hash) { zap.() unless hit; target == "aset" ? { a: 1 } : {} }
if via == "warn_send"
  Warning.define_singleton_method(:warn) { |m, **| zap.() if !hit && m.include?("block") }
end
r = begin
  case via
  when "send" then o.send(:foo, **kw)
  when "public_send" then o.public_send(:foo, **kw)
  when "__send__" then o.__send__(:foo, **kw)
  when "method_call" then o.method(:foo).call(**kw)
  when "mm"
    o.singleton_class.class_eval { def method_missing(n, *a, **k) = :mm }
    o.foo2(**kw)
  when "warn_send" then o.send(:foo, 1, 2) { }
  end
rescue => e
  e.class
end
r = r.is_a?(Integer) ? (r == o.object_id ? :object_id : :WRONG_INTEGER) : r
p [via, target, hit, r]
