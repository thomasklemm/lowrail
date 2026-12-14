# After the 2026-12-14 rebase: surplus args into inlined literal blocks that break or return
# non-locally (master 0a3142922f / 2d149e597a let such blocks inline). Output must match the interpreter.
out = []
probe = ->(name, &b) { r = 30.times.map { b.call rescue "#{$!.class}: #{$!.message}" }; out << "#{name}: #{r.uniq.inspect}" }

def y2 = yield(10, 20)
def y3 = yield(10, 20, 30)
def y3_twice
  a = yield(1, 2, 3)
  b = yield(4, 5, 6)
  [a, b]
end
def y3_ensure
  yield(7, 8, 9)
ensure
  $ens = ($ens || 0) + 1
end
def y3_loop
  i = 0
  while i < 5
    r = yield(i, i * 10, i * 100)
    i += 1
  end
  r
end

def brk_a = y3 { |a| break a + 1 }
def brk_none = y3 { break :none }
def brk_cond(n) = y3 { |a, b| break [a, b] if n.odd?; n }
def ret_a = (y3 { |a| return [:ret, a] }; :unreached)
def ret_cond(n) = (y3 { |a| return a * n if n > 1 }; [:fell, n])
def twice_brk(n) = y3_twice { |a, b| break [:brk, a, b] if a == 4 && n.even?; a + b }
def twice_ret(n) = (y3_twice { |a| return [:ret, a] if a == 4 && n.odd?; a }; :after)
def ens_ret = (y3_ensure { |a| return [:ret, a] }; :unreached)
def ens_brk = y3_ensure { |a, b| break b }
def loop_brk = y3_loop { |a, b| break [:brk, a, b] if a == 3; b }
def loop_ret = (y3_loop { |a| return [:ret, a] if a == 2; a }; :after)
def stack_live(x) = [x, y3 { |a| break a }, x * 2]
def nested = y2 { |a| y3 { |b| break [a, b] } }
def brk_raise = y3 { |a| raise ArgumentError, "a=#{a}" if a; break 1 }

probe.("break |a|") { brk_a }
probe.("break no params") { brk_none }
probe.("break |a,b| cond") { [brk_cond(1), brk_cond(2)] }
probe.("return |a|") { ret_a }
probe.("return cond") { [ret_cond(1), ret_cond(3)] }
probe.("two yields break") { [twice_brk(1), twice_brk(2)] }
probe.("two yields return") { [twice_ret(1), twice_ret(2)] }
probe.("ensure return") { ens_ret }
probe.("ensure break") { ens_brk }
probe.("loop break") { loop_brk }
probe.("loop return") { loop_ret }
probe.("live stack values") { stack_live(5) }
probe.("nested break") { nested }
probe.("break after raise") { brk_raise }
out << "ensure count #{$ens}"
puts out
if defined?(RubyVM::ZJIT) && RubyVM::ZJIT.enabled? && RubyVM::ZJIT.stats_enabled?
  s = RubyVM::ZJIT.stats
  warn "inline_block_count=#{s[:inline_block_count]} side_exit=#{s[:side_exit_count]}"
end
