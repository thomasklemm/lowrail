# The worst case for a class check that side-exits: it fails on every call, and the rest of the method, a loop, then
# runs in the interpreter. The receiver is a literal that a callee extends, so no profile can turn the check off.
#   ruby --zjit guard_then_loop.rb ITERATIONS
module Deco; end
def decorate(h) = h.extend(Deco)
def work(n)
  h = { a: 1 }
  decorate(h)
  x = h.size
  i = 0
  while i < n
    x += i & 3
    i += 1
  end
  x
end
n = Integer(ARGV.fetch(0))
i = 0
while i < 20_000; work(n); i += 1; end
t = Process.clock_gettime(Process::CLOCK_MONOTONIC)
i = 0
while i < 100_000; work(n); i += 1; end
puts format("%.3f", Process.clock_gettime(Process::CLOCK_MONOTONIC) - t)
