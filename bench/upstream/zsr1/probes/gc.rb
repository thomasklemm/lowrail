# GC stress / compaction over reuse, long arrays included; fresh Strings make a lost element visible.
def c(s, *a) = [s, a]
def ck(s, t = nil, *a, k: 0) = [s, t, a, k]
def call(x, y) = c(*x, y)
def callk(x, y) = ck(*x, y, k: 3)
bad = 0
[3, 7, 14, 15, 16, 17, 40].each do |l|
  mk = -> { Array.new(l) { |i| "s#{i}" } }
  eval "def call#{l}(x, y) = c(*x, y); def callk#{l}(x, y) = ck(*x, y, k: 3)"
  20.times { send(:"call#{l}", mk.(), 'e'); send(:"callk#{l}", mk.(), 'e') }
  ARGV[0] == 'compact' ? (GC.auto_compact = true) : nil
  GC.stress = true
  15.times do
    exp = mk.() << 'e'
    bad += 1 unless send(:"call#{l}", mk.(), 'e') == [exp[0], exp.drop(1)]
    bad += 1 unless send(:"callk#{l}", mk.(), 'e') == [exp[0], exp[1], exp.drop(2), 3]
  end
  GC.stress = false
end
p bad: bad
