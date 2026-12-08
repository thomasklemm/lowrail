module R
  refine Integer do
    def zz = :refined
  end
end
class Integer
  def zz = :plain
end
def yield1 = yield(1)
N = 30
out = {}
class G
  define_method(:bm) { [1].map(&:zz) }
  define_method(:bm_iseq) { yield1(&:zz) }
end
bl = proc { [1].map(&:zz) }
g = G.new
out[:before] = [N.times.map { g.bm }.uniq, N.times.map { g.bm_iseq }.uniq, N.times.map { bl.call }.uniq]
class G
  using R
end
out[:after_class_using] = [N.times.map { g.bm }.uniq, N.times.map { g.bm_iseq }.uniq]
using R
out[:after_main_using] = [N.times.map { g.bm }.uniq, N.times.map { g.bm_iseq }.uniq, N.times.map { bl.call }.uniq]
x = []
N.times { x << [1].map(&:zz) }
out[:main_block] = x.uniq
p out
