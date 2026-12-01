# Protected vs public sends with an explicit receiver, three method kinds; N calls per shape.
class Pt
  def initialize = (@x = 1)
  def iseq_pub = 1
  attr_reader :x
  def iseq_prot = 1
  protected :iseq_prot
  alias_method :ivar_pub, :x
  attr_reader :y
  alias_method :ivar_prot, :x
  protected :ivar_prot
end
class Hsh < Hash
  alias_method :get_pub, :[]
  alias_method :get_prot, :[]
  protected :get_prot
  def run_pub(o, n) = (i = 0; while i < n; o.get_pub(:a); i += 1; end)
  def run_prot(o, n) = (i = 0; while i < n; o.get_prot(:a); i += 1; end)
end
class Pt
  def run_iseq_pub(o, n) = (i = 0; while i < n; o.iseq_pub; i += 1; end)
  def run_iseq_prot(o, n) = (i = 0; while i < n; o.iseq_prot; i += 1; end)
  def run_ivar_pub(o, n) = (i = 0; while i < n; o.ivar_pub; i += 1; end)
  def run_ivar_prot(o, n) = (i = 0; while i < n; o.ivar_prot; i += 1; end)
  def run_empty(o, n) = (i = 0; while i < n; i += 1; end)
end
shape = ARGV.fetch(0); n = Integer(ARGV.fetch(1, "100000"))
o = Pt.new; h = Hsh.new; h[:a] = 1
call = case shape
  when "empty" then -> { o.run_empty(o, n) }
  when "iseq_pub", "iseq_prot", "ivar_pub", "ivar_prot" then -> { o.send("run_#{shape}", o, n) }
  when "get_pub" then -> { h.run_pub(h, n) }
  when "get_prot" then -> { h.run_prot(h, n) }
end
call.call # warm
GC.disable
call.call
