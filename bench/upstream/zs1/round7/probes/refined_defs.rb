module R
  refine Integer do
    def zz = :refined
  end
end
using R
class F
  define_method(:bm) { [1].map(&:zz) }
  define_method(:bm_iseq) { yield1(&:zz) }
  def im = [1].map(&:zz)
  def im_iseq = yield1(&:zz)
  def blk = proc { [1].map(&:zz) }
end
