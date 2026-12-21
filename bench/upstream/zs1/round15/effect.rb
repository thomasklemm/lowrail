def foo = yield(1)
def via_map(a) = a.map(&:succ)
def via_each(a) = a.each(&:succ)
def via_times = 3.times(&:succ)
def via_iseq = foo(&:succ)
def via_reject(a) = a.reject(&:odd?)
def fwd(&b) = foo(&b)
r = nil
50.times { r = [via_map([1, 2]), via_each([1]), via_times, via_iseq, via_reject([1, 2]), fwd { |x| x + 1 }] }
p r
