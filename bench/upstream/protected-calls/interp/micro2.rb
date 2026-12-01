# JIT-friendly: one send per call of a small method, called N times from a loop in a compiled method.
class Pt
  def initialize = (@x = 1)
  def iseq_pub = 1
  def iseq_prot = 1
  protected :iseq_prot
  attr_reader :x
  alias_method :ivar_pub, :x
  alias_method :ivar_prot, :x
  protected :ivar_prot
  attr_writer :w
  alias_method :aset_pub=, :w=
  alias_method :aset_prot=, :w=
  protected :aset_prot=
  def s_aset_pub(o) = (o.aset_pub = 1)
  def s_aset_prot(o) = (o.aset_prot = 1)
  def s_empty(o) = o
  def s_iseq_pub(o) = o.iseq_pub
  def s_iseq_prot(o) = o.iseq_prot
  def s_ivar_pub(o) = o.ivar_pub
  def s_ivar_prot(o) = o.ivar_prot
end
class Hsh < Hash
  alias_method :get_pub, :[]
  alias_method :get_prot, :[]
  protected :get_prot
  def s_get_pub(o) = o.get_pub(:a)
  def s_get_prot(o) = o.get_prot(:a)
end
def drive(r, m, n) = (i = 0; while i < n; r.__send__(m, r); i += 1; end)
def drive_e(r, n) = (i = 0; while i < n; r.s_empty(r); i += 1; end)
class HA < Hsh; end
class HB < Hsh; end
class HC < Hsh; end
shape = ARGV.fetch(0); n = Integer(ARGV.fetch(1))
r = shape.start_with?("get", "alt") ? Hsh.new.tap { _1[:a] = 1 } : Pt.new
ha, hb = HA.new, HB.new
h3 = [HA.new, HB.new, HC.new]
m = :"s_#{shape}"
body = case m
  when :s_empty then ->(k) { i = 0; while i < k; r.s_empty(r); i += 1; end }
  when :s_aset_pub then ->(k) { i = 0; while i < k; r.s_aset_pub(r); i += 1; end }
  when :s_aset_prot then ->(k) { i = 0; while i < k; r.s_aset_prot(r); i += 1; end }
  when :s_iseq_pub then ->(k) { i = 0; while i < k; r.s_iseq_pub(r); i += 1; end }
  when :s_iseq_prot then ->(k) { i = 0; while i < k; r.s_iseq_prot(r); i += 1; end }
  when :s_ivar_pub then ->(k) { i = 0; while i < k; r.s_ivar_pub(r); i += 1; end }
  when :s_ivar_prot then ->(k) { i = 0; while i < k; r.s_ivar_prot(r); i += 1; end }
  when :s_get_pub then ->(k) { i = 0; while i < k; r.s_get_pub(r); i += 1; end }
  when :s_get_prot then ->(k) { i = 0; while i < k; r.s_get_prot(r); i += 1; end }
  # two caller classes alternate on one receiver class: the remembered caller class misses every time
  when :s_alt_pub then ->(k) { i = 0; while i < k; (i.even? ? ha : hb).s_get_pub(r); i += 1; end }
  when :s_alt_prot then ->(k) { i = 0; while i < k; (i.even? ? ha : hb).s_get_prot(r); i += 1; end }
  when :s_alt3_pub then ->(k) { i = 0; while i < k; h3[i % 3].s_get_pub(r); i += 1; end }
  when :s_alt3_prot then ->(k) { i = 0; while i < k; h3[i % 3].s_get_prot(r); i += 1; end }
  when :s_alt1_prot then ->(k) { i = 0; while i < k; (i.even? ? ha : ha).s_get_prot(r); i += 1; end }
end
200.times { body.(10) }
GC.disable
body.(n)
