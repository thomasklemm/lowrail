require_relative 'bmethod_norefine'
module R
  refine Integer do
    def zz = :refined
  end
end
using R
N = 30
out = {}
# 5. unrefined bmethod called from a refined caller
out[:unrefined_bmethod] = N.times.map { D1.new.m }.uniq
out[:unrefined_bmethod_iseq] = N.times.map { D2.new.m }.uniq
# 6. same block ISEQ run with and without refinements via instance_exec from a refined module_eval
blk = proc { [1].map(&:zz) }
class D3; end
D3.define_method(:m, &blk)
out[:bmethod_local_blk] = N.times.map { D3.new.m }.uniq
# 7. refined bmethod alternating with unrefined bmethod at one call site
objs = [D1.new, D3.new]
out[:alternating] = (N * 2).times.map { |i| objs[i % 2].m }.each_slice(2).to_a.uniq
p out
