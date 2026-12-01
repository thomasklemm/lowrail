# Differential probe for inputs the builder's probe.rb does not cover. Run on master and head, diff the output.
$out = []
def rec(tag, &b)
  v = begin; b.call; rescue => e; [e.class, e.message.sub(/0x\h+/, "0x")]; end
  $out << [tag, v].inspect
end

class Owner
  def initialize(v = 1) = (@v = v)
  attr_reader :v; protected :v
  attr_writer :w; protected :w=
  protected def secret = @v
  protected def kp(a: 0, b: 0) = [a, b]
  protected def blk = yield(@v)
  protected def opt(x = 1, *r) = [x, r]
  protected :frozen?
  def wv = @w
end
S = Struct.new(:m) { protected :m, :m= }
class Base; def zs = :zs; def pz = :pz; end
class Zub < Base; protected :zs; def peek_zs(o) = o.zs; end
class Sup < Owner; protected def secret = [:sup, super]; end
module Peek
  def peek(o) = o.secret
  def peek_v(o) = o.v
  def write(o, x) = (o.w = x)
  def kwa(o) = o.kp(a: 1)
  def kwb(o) = o.kp(b: 2)
  def blk(o) = o.blk { _1 * 3 }
  def opt1(o) = o.opt(5)
  def optsplat(o, a) = o.opt(*a)
  def fz(o) = o.frozen?
  def sm(o) = o.m
  def sm_set(o, x) = (o.m = x)
end
[Owner, S, Base, Integer, NilClass, Symbol, Float, Class].each { _1.include(Peek) }
class Other; include Peek; end
class Child < Owner; end

own = Owner.new(2); ch = Child.new(3); oth = Other.new; sup = Sup.new(4)
r = Owner.new(7)
callers = [own, ch, oth, sup, 1, nil, :s, 1.5, Owner]
4.times do |i|
  callers.each_with_index do |c, j|
    %i[peek peek_v kwa kwb blk opt1 fz].each { |m| rec("#{m}#{j}") { c.__send__(m, r) } }
    rec("write#{j}") { c.write(r, [i, j]); r.wv }
    rec("optsplat#{j}") { c.optsplat(r, [1, 2, 3][0, i]) }
  end
end
# attr_writer on frozen receivers and many shapes from one caller class
fr = Owner.new(8).freeze
3.times { rec(:frozen_w) { own.write(fr, 1) } }
shapes = (0..6).map { |k| o = Owner.new(k); k.times { |t| o.instance_variable_set(:"@x#{t}", t) }; o }
3.times { shapes.each_with_index { |o, k| rec("shape_w#{k}") { own.write(o, k); o.wv }; rec("shape_r#{k}") { own.peek_v(o) } } }
# Struct members
st = S.new(1)
4.times { |i| rec(:st_get) { st.sm(S.new(i)) }; rec(:st_set) { s2 = S.new(0); st.sm_set(s2, i); s2.m }; rec(:st_oth) { oth.sm(st) } }
# zsuper: a public method made protected in a subclass
z = Zub.new
4.times { rec(:zs) { z.peek_zs(z) }; rec(:zs_base) { Base.new.zs } }
# a class's ancestors grow after it was denied, and after it passed
lt = Class.new { include Peek }.new
3.times { rec(:late0) { lt.peek(r) } }
lt.class.include(Module.new)
lt.class.superclass # no-op
# TracePoint c_call/c_return on kept protected attr_reader, Struct and builtin paths
3.times { rec(:pre_tp) { own.peek_v(r); own.fz(r); own.sm(S.new(9)) } }
ev = []
tp = TracePoint.new(:c_call, :c_return, :call, :return) { |t| ev << [t.event, t.method_id] if %i[v w= m m= frozen? secret].include?(t.method_id) }
tp.enable { 2.times { own.peek_v(r); own.write(r, 1); own.fz(r); st.sm(S.new(9)); st.sm_set(S.new(0), 2); own.peek(r) } }
rec(:tp) { ev }
3.times { rec(:post_tp) { [own.peek_v(r), own.fz(r), st.sm(S.new(9))] } }
# singleton class on a caller that passed, extend on a denied caller
x = Owner.new(9)
2.times { rec(:x) { x.peek(r) } }
x.extend(Module.new)
2.times { rec(:x_ext) { x.peek(r) } }
y = Other.new
rec(:y) { y.peek(r) }
y.extend(Module.new { def is_owner = 1 })
rec(:y_ext) { y.peek(r) }
# refinement activated later at a different call site
module RefS; refine(Owner) { protected def secret = :refined }; end
module UsesRef; using RefS; def self.peek(o) = o.secret; def self.peek2(c, o) = c.instance_exec(o) { _1.secret }; end
3.times { rec(:ref) { UsesRef.peek(r) }; rec(:ref_ok) { own.peek(r) }; rec(:ref_ie) { UsesRef.peek2(own, r) } }
# method redefined while a kept path exists, then visibility round trips
3.times { rec(:redef0) { own.peek(r) } }
class Owner; protected def secret = [:redef, @v]; end
3.times { rec(:redef1) { own.peek(r) }; rec(:redef_oth) { oth.peek(r) } }
class Owner; public :secret; end
2.times { rec(:pub) { oth.peek(r) } }
class Owner; protected :secret; end
2.times { rec(:prot) { oth.peek(r) }; rec(:prot_own) { own.peek(r) } }
# compaction moves the remembered caller class
3.times { rec(:pre_compact) { ch.peek(r) } }
begin
  GC.verify_compaction_references(expand_heap: true, toward: :empty)
rescue NotImplementedError
end
3.times { rec(:post_compact) { ch.peek(r) }; rec(:post_compact_oth) { oth.peek(r) } }
# GC.stress with fresh caller classes
GC.stress = true
6.times { |i| k = Class.new(i.even? ? Owner : Object) { include Peek }; rec("stress#{i.even?}") { k.allocate.peek(r) } }
GC.stress = false
puts $out
