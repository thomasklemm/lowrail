klass = Class.new { attr_accessor :foo }
st = Struct.new(:bar)
o = klass.new; s = st.new(1)
def run(o, s) = 1000.times { o.foo; o.foo = 1; s.bar }
%i[c_return c_call].each do |ev|
  tp = TracePoint.new(ev) {}
  tp.enable do
    run(o, s)
    a = GC.stat(:total_allocated_objects)
    run(o, s)
    b = GC.stat(:total_allocated_objects)
    puts "#{ev}: #{b - a} objects for 3000 calls"
  end
end
a = GC.stat(:total_allocated_objects); run(o, s); puts "no hook: #{GC.stat(:total_allocated_objects) - a}"
