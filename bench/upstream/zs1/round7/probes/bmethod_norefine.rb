# Unrefined file: bmethods defined here, called from a refined file.
class Integer
  def zz = :plain
end
class D1
  define_method(:m) { [1].map(&:zz) }
end
def yield1 = yield(1)
class D2
  define_method(:m) { yield1(&:zz) }
end
