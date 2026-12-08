a = Class.new { def m = 1 }
b = Class.new(a)
c = Class.new(b)
b.define_method(:n, a.instance_method(:m))
b.send(:private, :n)
3.times { c.new.send(:n) }
b.alias_method :n, :m
p b.instance_method(:n).super_method
