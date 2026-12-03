# Box created and Symbol#to_proc redefined in main box before ZJIT is enabled
b = Ruby::Box.new
class Symbol
  def to_proc = proc { |x| x + 10 }
end
RubyVM::ZJIT.enable
def foo = yield(1)
def t = foo(&:succ)
r = nil
20.times { r = [t, [1].map(&:succ)] }
p r
