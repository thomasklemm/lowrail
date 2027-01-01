# Recurse to a VM stack overflow through reused rest arrays and check every frame's arguments.
$bad = 0
def chk(ok) = ($bad += 1 unless ok)
def rl(d, s, *a) = (chk(s == 1 && a == [2, 3, :t]); $d = d; rl(d + 1, *XS, :t))
def re(*a) = (chk(a == [1, 2, 3, :t]); $d += 1; re(*XS, :t))
def ro(s, o = nil, *a, k: 5) = (chk(s == 1 && o == 2 && a == [3, :t] && k == 7); $d += 1; ro(*XS, :t, k: 7))
def leaf(s, *a) = (chk(s == 1 && a == [2, 3, :t]); a)
def rn(n) = (leaf(*XS, :t); $d = n; rn(n + 1))
def rb(s, *a) = (chk(s == 1 && a == [2, 3, :t]); $d += 1; [0].each { rb(*XS, :t) })
XS = [1, 2, 3].freeze
pad = ->(n, &b) { n == 0 ? b.call : pad.(n - 1, &b) }
ok = 0
12.times do |i|
  [-> { rl(0, *XS, :t) }, -> { re(*XS, :t) }, -> { ro(*XS, :t, k: 7) }, -> { rn(0) }, -> { rb(*XS, :t) }].each do |f|
    $d = 0
    begin; pad.(i, &f); rescue SystemStackError; ok += 1 if $d > 20; end
  end
end
p [ok, $bad]
