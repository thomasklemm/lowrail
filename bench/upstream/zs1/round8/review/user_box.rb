RubyVM::ZJIT.enable unless RubyVM::ZJIT.enabled?
b = Ruby::Box.new
b.eval(<<~R)
  class Symbol
    def to_proc = proc { |x| x + 10 }
  end
  def run
    r = nil
    i = 0
    while i < 6
      1.times { |j| r = [j].map(&:succ) }
      i += 1
    end
    r
  end

R
p [b.eval("run"), [0].map(&:succ), RubyVM::ZJIT.enabled?]
