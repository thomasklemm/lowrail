# ruby attr.rb KIND: ivar | ivar_trace | struct_aref | struct_aset ; to_hash for ** removes the called method mid-call
KEEP = []
def deep(n, &b) = n.zero? ? b.call : deep(n - 1, &b)
kind = ARGV[0]
klass = case kind
when "ivar", "ivar_trace" then Class.new { attr_reader :foo; def initialize = @foo = :ok }
when "struct_aref" then Struct.new(:foo)
when "struct_aset" then Struct.new(:bar) { alias_method :foo, :bar= }
end
o = kind.start_with?("struct") ? klass.new(:ok) : klass.new
hit = false
k = Object.new
k.define_singleton_method(:to_hash) do
  unless hit
    hit = true
    klass.send(:remove_method, :foo)
    deep(200) { GC.start; GC.start; 60_000.times { |i| KEEP << Object.new << [i, i] << [i]*5 << "x#{i}" << {a: i} << (1.0*i) << Class.new }; KEEP << ObjectSpace.each_object(Class).map { 1 } }
  end
  kind == "struct_aset" ? { a: 1 } : {}
end
def call(o, k) = o.foo(**k)
3.times { call(o, kind == "struct_aset" ? { a: 1 } : {}) }
TracePoint.new(:c_call) {}.enable if kind == "ivar_trace"
r = call(o, k); p [hit, r]
