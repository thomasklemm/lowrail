def run(prior:, priv:, warm:)
  a = Class.new { def m = 1 }
  b = Class.new(a)
  c = Class.new(b)
  if prior
    b.define_method(:n, a.instance_method(:m))
    b.send(:private, :n) if priv
  end
  c.new.send(:n) if warm && prior
  b.alias_method :n, :m
  sm = b.instance_method(:n).super_method
  [prior, priv, warm, sm ? :superclass_m : nil, b.public_method_defined?(:n)]
end
[[false,false,false],[true,false,false],[true,false,true],[true,true,false],[true,true,true]].each do |pr, pv, w|
  p run(prior: pr, priv: pv, warm: w)
end
