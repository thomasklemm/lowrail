# k0kubun's repro with ZJIT enabled at runtime, after the main box (and a user box) exist.
box = Ruby::Box.new if defined?(Ruby::Box) && ENV["RUBY_BOX"] == "1"
class Symbol
  def to_proc = proc { |x| x + 10 }
end
RubyVM::ZJIT.enable
result = nil
i = 0
while i < 40
  1.times { |j| result = [j].map(&:succ) }
  i += 1
end
p result
