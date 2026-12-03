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
