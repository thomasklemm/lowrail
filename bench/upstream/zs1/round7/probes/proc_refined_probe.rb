module R
  refine Integer do
    def zz = :refined
  end
end
class Integer
  def zz = :plain
end
N = 30
out = {}
def run(&b) = b.call
def yld = yield
pr = proc { [1].map(&:zz) }.refined(R)
out[:call] = N.times.map { pr.call }.uniq
out[:yield] = N.times.map { yld(&pr) }.uniq
out[:block_arg] = N.times.map { run(&pr) }.uniq
class E; end
begin
  E.define_method(:m, &proc { [1].map(&:zz) }.refined(R))
  out[:bmethod] = N.times.map { E.new.m }.uniq
rescue => e
  out[:bmethod] = e.class
end
pr2 = proc { [1].map(&:zz) }.refined(R)
out[:instance_exec] = N.times.map { 1.instance_exec(&pr2) }.uniq
def yld1 = yield(1)
pr3 = proc { yld1(&:zz) }.refined(R)
out[:iseq_callee] = N.times.map { pr3.call }.uniq
p out
