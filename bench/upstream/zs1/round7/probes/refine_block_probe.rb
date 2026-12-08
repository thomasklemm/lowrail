class Integer
  def zz = :plain
end
def yield1 = yield(1)
module R2
  refine Integer do
    def zz = :refined
    define_method(:bm_in_refine) { [1].map(&:zz) }
    define_method(:bm_in_refine_iseq) { yield1(&:zz) }
    def m_in_refine = [1].map(&:zz)
  end
end
module RS
  refine Symbol do
    def to_proc = proc { |x| :sym_refined }
  end
end
class H
  using RS
  define_method(:bm_sym) { [1].map(&:zz) }
  def m_sym = [1].map(&:zz)
end
N = 30
out = {}
using R2
out[:bm_in_refine] = N.times.map { 1.bm_in_refine }.uniq
out[:bm_in_refine_iseq] = N.times.map { 1.bm_in_refine_iseq }.uniq
out[:m_in_refine] = N.times.map { 1.m_in_refine }.uniq
h = H.new
out[:refined_to_proc_bm] = N.times.map { h.bm_sym }.uniq
out[:refined_to_proc_m] = N.times.map { h.m_sym }.uniq
p out
