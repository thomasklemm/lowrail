module R
  refine Integer do
    def zz = :refined
  end
end
class Integer
  def zz = :plain
end
N = 30
out = {}

# A: refined bmethod invoked from C (send/public_send/__send__/Method#call/bind_call/method_missing)
module Defs
  using R
  class A; define_method(:m) { [1].map(&:zz) }; end
end
a = Defs::A.new
out[:send] = N.times.map { a.send(:m) }.uniq
out[:public_send] = N.times.map { a.public_send(:m) }.uniq
out[:__send__] = N.times.map { a.__send__(:m) }.uniq
mm = a.method(:m)
out[:method_call] = N.times.map { mm.call }.uniq
um = Defs::A.instance_method(:m)
out[:bind_call] = N.times.map { um.bind_call(a) }.uniq
out[:to_proc_call] = N.times.map { mm.to_proc.call }.uniq
class MM
  def method_missing(n, *) = Defs::A.new.send(:m)
end
out[:mm] = N.times.map { MM.new.foo }.uniq

# B: super inside bmethods
class PB; def s(x) = x.map(&:zz); end
module Defs
  class B < PB; define_method(:s) { |x| [super(x), x.map(&:zz)] }; end
end
out[:super] = N.times.map { Defs::B.new.s([1]) }.uniq

# C: bmethod with &blk param, passing &:zz and calling blk
module Defs
  class C; define_method(:m) { |&b| [b ? b.call(1) : nil, [1].map(&:zz)] }; end
end
out[:blockparam] = N.times.map { Defs::C.new.m(&:zz) }.uniq

# D: instance_exec / class_exec of the bmethod's block inside a bmethod
module Defs
  BLK = proc { [1].map(&:zz) }
  class D; define_method(:m) { [instance_exec(&BLK), Integer.class_exec(&BLK)] }; end
end
out[:exec] = N.times.map { Defs::D.new.m }.uniq

# E: eval/binding.eval in bmethods
module Defs
  class E; define_method(:m) { [eval("[1].map(&:zz)"), binding.eval("[1].map(&:zz)")] }; end
end
out[:eval] = N.times.map { Defs::E.new.m }.uniq

# F: unrefined bmethod, run from send etc
class F; define_method(:m) { [1].map(&:zz) }; end
out[:F_send] = N.times.map { F.new.send(:m) }.uniq

# G: define_singleton_method
module Defs
  OBJ = Object.new
  OBJ.define_singleton_method(:m) { [1].map(&:zz) }
end
out[:singleton] = N.times.map { Defs::OBJ.m }.uniq

# H: shareable proc as bmethod
module Defs
  SP = Ractor.make_shareable(proc { [1].map(&:zz) })
  class H; define_method(:m, &SP); end
  class H2; define_method(:m, SP); end
end
out[:shareable] = N.times.map { [Defs::H.new.m, Defs::H2.new.m] }.uniq

# I: Enumerator / Fiber
module Defs
  class I; define_method(:m) { Enumerator.new { |y| y << [1].map(&:zz) }.next }; end
  class I2; define_method(:m) { Fiber.new { [1].map(&:zz) }.resume }; end
end
out[:enum] = N.times.map { [Defs::I.new.m, Defs::I2.new.m] }.uniq
GC.compact rescue nil
out[:after_compact] = N.times.map { [a.m, Defs::B.new.s([1])] }.uniq
p out
