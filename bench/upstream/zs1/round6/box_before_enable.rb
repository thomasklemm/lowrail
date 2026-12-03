box = Ruby::Box.new
box.eval(<<~BOXED)
  class Symbol
    def to_proc = proc { |x| x + 10 }
  end
  module Boxed
    def self.foo = yield 1
    def self.test = foo(&:succ)
  end
BOXED
RubyVM::ZJIT.enable if defined?(RubyVM::ZJIT) && ARGV[0] == "enable"
p 40.times.map { box::Boxed.test }.uniq
main = nil
40.times { 1.times { |j| main = [j].map(&:succ) } }
p main
