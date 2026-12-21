module R
  refine Integer do
    def zz = :refined
  end
end
using R
class G
  def a(x) = x.map(&:zz)
  def i = yield1(&:zz)
end
