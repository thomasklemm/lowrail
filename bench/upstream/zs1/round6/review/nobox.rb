def foo = yield(1)
def t = foo(&:succ)
20.times { t }
class Symbol
  def to_proc = proc { |x| x + 10 }
end
p [t, [1].map(&:succ), 1.times.map { [1].map(&:succ) }]
