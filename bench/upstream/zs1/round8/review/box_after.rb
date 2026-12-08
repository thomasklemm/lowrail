RubyVM::ZJIT.enable unless RubyVM::ZJIT.enabled?
def f = [0].map(&:succ)
5.times { f }
Ruby::Box.new
class Symbol
  def to_proc = proc { |x| x + 10 }
end
p f
