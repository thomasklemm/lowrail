# The receiver's class is known from a literal, and a callee gives it a singleton class before the sends, so the
# receiver's type stays Hash and only a class check can notice. HOW: def, extend, dsm (define_singleton_method),
# param (one parameter read, decorated, read again).
#   ruby --zjit known_decorated.rb HOW [stats]
module Deco; end
how = ARGV.fetch(0)
case how
when "def" then eval "def decorate(h)\n def h.extra = nil\nend"
when "dsm" then eval "def decorate(h) = h.define_singleton_method(:extra) { nil }"
else eval "def decorate(h) = h.extend(Deco)"
end
def literal
  h = { a: 1 }
  decorate(h)
  h[:a] + h.size + h.size + h.length + h.size + h.length
end
def param(h)
  x = h[:a]
  decorate(h)
  x + h[:a] + h.size + h.length + h.size + h.length
end
def outer_literal = literal + 1
def outer_param = param({ a: 1 }) + 1
run = how == "param" ? ->(n) { i = 0; while i < n; outer_param; i += 1; end } : ->(n) { i = 0; while i < n; outer_literal; i += 1; end }
run.(100_000)
t = Process.clock_gettime(Process::CLOCK_MONOTONIC)
run.(1_000_000)
el = Process.clock_gettime(Process::CLOCK_MONOTONIC) - t
out = format("%-6s %.3f", how, el)
if ARGV[1] == "stats"
  s = RubyVM::ZJIT.stats
  out << " " << %i[side_exit_count exit_patchpoint_no_singleton_class exit_guard_no_singleton_class exit_guard_type_failure
    send_fallback_singleton_class_seen send_fallback_send_megamorphic dynamic_send_count singleton_class_seen_guard_count nosc_extra_version_count invalidation_count].map { "#{_1}=#{s[_1]}" }.join(" ")
end
puts out
