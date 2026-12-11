def run(warm)
  p0 = Class.new { def m = [:p] }
  a = Class.new(p0) { def m = [:a, *super] }
  b = Class.new(a)
  c = Class.new(b)
  b.define_method(:n, a.instance_method(:m))
  b.send(:private, :n)
  c.new.send(:n) if warm
  b.alias_method :n, :m
  [warm, b.new.send(:n), c.new.send(:n), b.instance_method(:n).super_method&.owner == a]
end
p run(false), run(true)
