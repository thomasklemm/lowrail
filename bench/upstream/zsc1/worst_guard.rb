# Worst cases for a failing class check in an ISEQ's last version. The ISEQ first uses up its versions on method
# redefinition (as boot and code loading do) while it only sees plain receivers, then meets a phase in which a share
# of the receivers has a singleton class. The lookup method is too big to inline.
#   ruby --zjit worst_guard.rb SHAPE PERCENT [stats]
# SHAPE: one   - one send per call          many - eight sends per call
#        known - the receiver is built in the method and a callee decorates it before the sends
#        mega  - receivers of 12 classes, each decorated
shape = ARGV.fetch(0)
pct = Integer(ARGV.fetch(1))
module Deco; def extra = 1; end
class Help; def self.h = 0; end
class Box
  def initialize(v) = @v = v
  def get(_k) = @v
  def big(a) = a
end
CLASSES = Array.new(12) { Class.new(Box) }
def one(h)
  x = h.fetch(:a)
  y = [x, Help.h]
  y.first + y.size
end
def many(h)
  x = h.fetch(:a) + h.size + h.length + h.fetch(:b)
  y = h.key?(:a) ? h.fetch(:b) + h.size + h.length : 0
  z = [x, y, Help.h]
  z.first + z.size
end
def maybe(h, d) = (h.extend(Deco) if d)
def known(d)
  h = { a: 1, b: 2 }
  maybe(h, d)
  z = [h.fetch(:a) + h.size, Help.h]
  z.first + z.size
end
def mega(o)
  x = o.get(:a)
  y = [x, Help.h]
  y.first + y.size
end
PLAIN = Array.new(100) { { a: 1, b: 2 } }
MIXED = Array.new(100) { |i| h = { a: 1, b: 2 }; h.extend(Deco) if (i * 37) % 100 < pct; h }
PLAIN_O = Array.new(100) { |i| CLASSES[0].new(1) }
MIXED_O = Array.new(100) { |i| o = CLASSES[i % 12].new(1); o.extend(Deco) if (i * 37) % 100 < pct; o }
run = case shape
when "one" then ->(m) { (m ? MIXED : PLAIN).each { |h| one(h) } }
when "many" then ->(m) { (m ? MIXED : PLAIN).each { |h| many(h) } }
when "known" then ->(m) { 100.times { |i| known(m && (i * 37) % 100 < pct) } }
when "mega" then ->(m) { (m ? MIXED_O : PLAIN_O).each { |o| mega(o) } }
end
spend = Integer(ENV.fetch("SPEND", "3"))
50.times { run.(false) }
spend.times do
  Help.define_singleton_method(:h) { 0 }
  50.times { run.(false) }
end
# a Hash and a Box singleton class elsewhere, while the site still sees plain receivers
2.times { { a: 1 }.extend(Deco); CLASSES[0].new(1).extend(Deco); 50.times { run.(false) } }
200.times { run.(true) }
t = Process.clock_gettime(Process::CLOCK_MONOTONIC)
20_000.times { run.(true) }
el = Process.clock_gettime(Process::CLOCK_MONOTONIC) - t
out = format("%-5s %3d%% %.3f", shape, pct, el)
if ARGV[2] == "stats"
  s = RubyVM::ZJIT.stats
  out << " " << %i[side_exit_count exit_patchpoint_no_singleton_class exit_guard_no_singleton_class exit_guard_type_failure
    send_fallback_singleton_class_seen singleton_class_seen_guard_count nosc_extra_version_count invalidation_count code_region_bytes].map { "#{_1}=#{s[_1]}" }.join(" ")
end
puts out
