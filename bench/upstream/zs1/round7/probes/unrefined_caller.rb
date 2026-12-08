class Integer
  def zz = :plain
end
def yield1 = yield(1)
require_relative 'refined_defs'
N = 30
f = F.new
pr = f.blk
out = {}
out[:bmethod] = N.times.map { f.bm }.uniq
out[:bmethod_iseq] = N.times.map { f.bm_iseq }.uniq
out[:method] = N.times.map { f.im }.uniq
out[:method_iseq] = N.times.map { f.im_iseq }.uniq
out[:proc] = N.times.map { pr.call }.uniq
def yld = yield
out[:proc_yield] = N.times.map { yld(&pr) }.uniq
p out
