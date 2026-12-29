KEEP = []
def deep(n, &b) = n.zero? ? b.call : deep(n - 1, &b)
klass = Class.new
klass.define_method(:foo, Kernel.instance_method(:object_id))
Class.new(klass) if ARGV[0] == "sub"
o = klass.new
hit = false
k = Object.new
k.define_singleton_method(:to_hash) do
  unless hit
    hit = true
    klass.remove_method(:foo)
    deep(200) { GC.start; GC.start; 100_000.times { |i| KEEP << Object.new << [i, i] << "x#{i}" } }
  end
  {}
end
def call(o, k) = o.foo(**k)
3.times { call(o, {}) }
r = call(o, k); p [hit, r]
