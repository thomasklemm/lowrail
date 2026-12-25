class A; def each_it = yield(1); def run(&b) = b.call(2); end
class B; def each_it = yield(10); def run(&b) = b.call(20); end
def m(o) = [o.each_it(&:succ), o.map_it(&:succ)] rescue nil
def call(o) = o.each_it(&:succ)
def poly(xs) = xs.map(&:to_s)
r = nil
objs = [A.new, B.new]
60.times { |i| o = objs[i % 2]; r = [call(o), poly(i.even? ? [1, 2] : {a: 1})] }
p r
