# Control: two fresh graphs, files added in opposite order, must agree.
arg = ARGV.dup; load File.join(__dir__, "edits.rb")
n = bad = 0
(0...arg[2].to_i + 0).each { |seed| r = Random.new(seed); st = FILES.to_h { [_1, Array.new(r.rand(1..3)) { POOL.sample(random: r).(r) }] }; next unless valid?(st)
  n += 1; d = diff(fresh(st), fresh(st, st.keys.reverse)); (bad += 1; p seed, st, d.first(3) if bad < 3) unless d.empty? }
puts "control features=#{arg[1]} states=#{n} differing=#{bad}"
