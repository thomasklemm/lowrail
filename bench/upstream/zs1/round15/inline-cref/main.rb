class Integer
  def zz = :plain
end
def yield1 = yield(1)
require_relative 'defs'
g = G.new
r = nil
60.times { r = [g.a([1]), g.i] }
p r
