# Differential probe for the protected-call cache: run on base and prototype, diff the output.
$out = []
def rec(tag, &b)
  v = begin; b.call; rescue NoMethodError => e; [:denied, e.message[/protected method '[^']+'/]]; rescue => e; [e.class]; end
  $out << [tag, v].inspect
end

class Owner
  def initialize(v = 1) = (@v = v)
  protected def secret = @v
  attr_reader :v; protected :v
  attr_writer :w; protected :w=
  alias_method :al, :secret; protected :al
  protected :frozen?, :class, :then
  define_method(:bm) { @v * 10 }; protected :bm
  def call(o, m, *a) = o.__send__(:_dispatch, self, o, m, *a)
  def peek(o) = [o.secret, o.v, (o.w = 3), o.al, o.frozen?, o.class, o.bm]
end
module Peeker
  def peek_from(o) = [o.secret, o.v, o.al, o.frozen?, o.bm]
end
class Child < Owner; end
class Sibling; include Peeker; end
Owner.include(Peeker)
owners = [Owner.new(1), Child.new(2), Owner.new("s")]
s = Sibling.new
o2 = Owner.new(5)
200.times do |i|
  a = owners[i % 3]
  rec("own#{i % 3}") { a.peek_from(o2) }
  rec("sib#{i % 7}") { s.peek_from(o2) } if i % 7 == 0
end
# threads
ts = 4.times.map { |t| Thread.new { 2000.times.map { |i| ((t + i).even? ? owners[i % 3] : s).peek_from(o2) rescue :denied }.tally } }
rec(:threads) { ts.map(&:value) }
# singleton class appears on a caller that passed
x = Owner.new(9)
rec(:x1) { x.peek_from(o2) }
def x.extra = 1
rec(:x2) { x.peek_from(o2) }
y = Sibling.new
rec(:y1) { y.peek_from(o2) }
y.extend(Module.new { def is_a_owner = 1 })
rec(:y2) { y.peek_from(o2) }
# include the owner module after caching: Sibling becomes kind_of a module owner
module Secretive; protected def ms = :ms; end
class Holder; include Secretive; include Peeker; def peek_m(o) = o.ms; end
class Late; def peek_m(o) = o.ms; end
h = Holder.new; l = Late.new
3.times { rec(:hm) { h.peek_m(h) }; rec(:lm) { l.peek_m(h) } }
Late.include(Secretive)
3.times { rec(:lm2) { l.peek_m(h) }; rec(:hm2) { h.peek_m(h) } }
# visibility and redefinition after caching
class Owner; public :secret; end
rec(:pub1) { s.peek_from(o2) }
class Owner; private :secret; end
rec(:priv1) { owners[0].peek_from(o2) }
class Owner; protected :secret; end
3.times { rec(:prot_again) { owners[0].peek_from(o2) }; rec(:prot_sib) { s.peek_from(o2) } }
Owner.prepend(Module.new { protected def secret = [:prepended, super] })
3.times { rec(:prep) { owners[1].peek_from(o2) }; rec(:prep_sib) { s.peek_from(o2) } }
o2.singleton_class.class_eval { protected def secret = :single }
3.times { rec(:single) { owners[0].peek_from(o2) } }
# shapes: one caller class, receivers with different shapes
class Shp; attr_reader :a; protected :a; def initialize(k) = (k.times { |i| instance_variable_set("@x#{i}", i) }; @a = k); def r(o) = o.a; end
sh = (0..5).map { Shp.new(_1) }
30.times { |i| rec("shape#{i % 6}") { sh[0].r(sh[i % 6]) } }
# BasicObject callers via instance_exec
class BOwner < BasicObject; protected def sec = 47; def blk = ->(o) { o.sec }; end
class BChild < BOwner; end
bo = BOwner.new; blk = bo.blk
5.times { rec(:bo) { bo.instance_exec(bo, &blk) }; rec(:bc) { BChild.new.instance_exec(bo, &blk) }; rec(:bb) { BasicObject.new.instance_exec(bo, &blk) }; rec(:main) { blk.(bo) } }
# refinements
class ROwner; protected def rs = 1; end
module R; refine(ROwner) { protected def rs = 2 }; end
class ROwner; using R; def r(o) = o.rs; end
module ROut; using R; def self.r(o) = o.rs; end
ro = ROwner.new
5.times { rec(:ref_in) { ro.r(ro) }; rec(:ref_out) { ROut.r(ro) } }
# module_function, send, public_send
module MF; module_function; def mf = 1; end
rec(:mf) { MF.mf }
5.times { rec(:send) { o2.send(:secret) }; rec(:psend) { o2.public_send(:secret) }; rec(:mm) { o2.secret } }
# anonymous caller classes with GC and compaction in between
caller_ok = ->(i) { Class.new(Owner) { def go(o) = o.v } }
caller_no = ->(i) { Class.new { def go(o) = o.v } }
target = Owner.new(:t)
40.times do |i|
  k = (i.even? ? caller_ok : caller_no).(i).new
  rec("anon#{i.even?}") { k.go(target) }
  k = nil
  i % 4 == 0 ? GC.start : (GC.compact rescue nil)
end
puts $out
