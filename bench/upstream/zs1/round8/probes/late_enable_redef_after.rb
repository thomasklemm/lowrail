# A box (with RUBY_BOX=1) exists before ZJIT is enabled at runtime; Symbol#to_proc is redefined afterwards.
box = Ruby::Box.new if ENV["RUBY_BOX"] == "1"
RubyVM::ZJIT.enable
class Symbol
  def to_proc = proc { |x| x + 10 }
end
result = nil
i = 0
while i < 40
  1.times { |j| result = [j].map(&:succ) }
  i += 1
end
p result
