# Ractors share call caches: allowed and denied callers of the same protected methods, mixed kinds.
class Owner
  def initialize(v) = (@v = v; freeze)
  protected def secret = @v
  attr_reader :v; protected :v
  alias_method :fz, :frozen?; protected :fz
  protected :frozen?
  def peek(o) = [o.secret, o.v, o.frozen?, o.fz]
end
class Other; def peek(o) = (o.secret rescue :denied); end
OWNER = Ractor.make_shareable(Owner.new(7))
rs = 8.times.map do |t|
  Ractor.new(t) do |t|
    c = t.even? ? Owner.new(t) : Other.new
    d = t.even? ? Other.new : Owner.new(t)
    r = Hash.new(0)
    50_000.times { |i| r[(i.even? ? c : d).peek(OWNER)] += 1 }
    r
  end
end
p rs.map(&:value)
