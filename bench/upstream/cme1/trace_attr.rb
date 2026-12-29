# TracePoint c_call/c_return around attr writer, attr reader and Struct calls with a removing to_hash
KEEP = []
def deep(n, &b) = n.zero? ? b.call : deep(n - 1, &b)
res = []
[[Class.new { attr_writer :x; alias_method :foo, :x= }, 1], [Class.new { attr_reader :foo }, 0],
 [Struct.new(:foo), 0], [Struct.new(:x) { alias_method :foo, :x= }, 1]].each do |klass, arity|
  o = klass.ancestors.include?(Struct) ? klass.new(nil) : klass.new
  hit = false
  k = Object.new
  k.define_singleton_method(:to_hash) do
    unless hit
      hit = true; klass.send(:remove_method, :foo)
      deep(100) { GC.start; 20_000.times { |i| KEEP << Object.new << "x#{i}" } }
    end
    arity == 1 ? { a: 1 } : {}
  end
  events = []
  tp = TracePoint.new(:c_call, :c_return) { |t| events << [t.event, t.method_id] if t.method_id == :foo || t.method_id == :x= }
  tp.enable { res << [o.foo(**k), events] }
end
p res
