# PatchPoints of an inlined callee hoisted to just before its frame push replay the send.
# Warm up, invalidate what the callee relies on, call again. Run with --zjit-max-versions=1 so the exit is taken.
def reply(v) = v
def lead(s, *a) = [s, a, reply(s)]
def call_lead(x, y) = [:prefix, lead(*x, y)]
def opt(s, t = :dt, *a) = [s, t, a, reply(s)]
def call_opt(x, y) = [:prefix, opt(*x, y)]
def kw(s, *a, k: 0) = [s, a, k, reply(s)]
def call_kw(x, y) = [:prefix, kw(*x, y)]
def exact(*a) = [a, reply(1)]
def call_exact(x, y) = [:prefix, exact(*x, y)]
def pre(z, s, *a) = [z, s, a, reply(s)]
def call_pre(x, y) = [:prefix, pre(0, *x, y)]
def post(s, *a, z) = [s, a, z, reply(s)]
def call_post(x, y) = [:prefix, post(*x, y)]
def inner(s, *a) = [s, a, reply(s)]
def outer(s, *a) = [s, a.dup, inner(*a, s)]
def call_nested(x, y) = [:prefix, outer(*x, y)]
def call_blk(x, y, &b) = [:prefix, lead(*x, y, &b)]
def call_all(x, y) = [lead(*x, y), opt(*x, y), lead(*x, y)]
CALLS = %i[call_lead call_opt call_exact call_kw call_pre call_post call_nested call_blk call_all]
x = [1, 2, 3]
CALLS.each { |m| 5.times { send(m, x, 4) } }
def reply(v) = [:changed, v]
CALLS.each { |m| 3.times { puts "#{m}: #{send(m, x, 4).inspect}" } }
puts x.inspect
warn RubyVM::ZJIT.stats[:exit_patchpoint_method_redefined] if defined?(RubyVM::ZJIT) && RubyVM::ZJIT.enabled? && RubyVM::ZJIT.stats_enabled?
