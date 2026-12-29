# hook_remove.rb KIND VIA : a c_call TracePoint removes the attr/Struct method being called
kind, via = ARGV
KEEP = []
def deep(n, &b) = n.zero? ? b.call : deep(n - 1, &b)
c = case kind
when "reader" then Class.new { attr_reader :foo; def initialize = @foo = :ok }
when "writer" then Class.new { attr_writer :bar; alias_method :foo, :bar= }
when "aref" then Struct.new(:foo)
when "aset" then Struct.new(:bar) { alias_method :foo, :bar= }
end
o = kind == "aref" ? c.new(:ok) : c.new
args = %w[writer aset].include?(kind) ? [:ok] : []
f = via == "c" ? ->{ o.public_send(:foo, *args) } : (args.empty? ? ->{ o.foo } : ->{ o.foo(:ok) })
f.() if via == "c" 
hit = false
evs = []
tp = TracePoint.new(:c_call, :c_return) do |t|
  if t.callee_id == :foo
    evs << [t.event, t.method_id, t.defined_class == c]
    unless hit
      hit = true
      c.send(:remove_method, :foo)
      deep(100) { 3.times { GC.start; 50_000.times { |i| KEEP << Object.new << [i, i] << Class.new.new } } }
    end
  end
end
r = tp.enable { f.() }
p [hit, r, evs]
