class Integer
  def zz = :plain
end
class K
  define_method(:m) { [:orig, [1].map(&:zz)] }
  def d = [:origd, [1].map(&:zz)]
end
module RK
  refine Integer do
    def zz = :refined
  end
  refine K do
    define_method(:m) { [:ref, [1].map(&:zz), super()] }
    def d = [:refd, [1].map(&:zz), super()]
    define_method(:n) { [:refn, [1].map(&:zz)] }
  end
end
N = 30
k = K.new
def unref(k) = [k.m, k.d]
module UseIt
  using RK
  def self.ref(k) = [k.m, k.d, k.n]
  def self.sendit(k) = [k.send(:m), k.method(:m).call]
end
out = []
N.times { out << [unref(k), UseIt.ref(k), UseIt.sendit(k)] }
p out.uniq
