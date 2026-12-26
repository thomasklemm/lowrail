# Worst case for a class-pointer guard: a lookup site warmed with plain Hashes, invalidated by a Hash singleton
# class elsewhere, recompiled while plain Hashes still arrive (so it guards on Hash), then fed only receivers that a
# callee gave a singleton class just before the lookup. Master falls back to a dynamic send there; the guard fails
# on every call until a recompile, and forever in a final version. Usage: ruby --zjit [--zjit-max-versions=N] final_guard_repro.rb [stats]
def decorate(h)
  def h.extra = nil
  h
end
def lookup(h) = h[:a] + h.size
def request(dec)
  h = { a: 1 }
  decorate(h) if dec
  lookup(h)
end
5_000.times { request(false) }   # compile 1: plain receivers, assumes no Hash singleton class
request(true)                    # one decorated receiver invalidates it for singleton class creation
5_000.times { request(false) }   # compile 2 on plain receivers: the proposal guards on Hash, master sends dynamically
2_000.times { request(true) }    # phase change: only decorated receivers from here
t = Process.clock_gettime(Process::CLOCK_MONOTONIC)
1_000_000.times { request(true) }
el = Process.clock_gettime(Process::CLOCK_MONOTONIC) - t
line = format("%.3fs", el)
if ARGV[0] == "stats"
  s = RubyVM::ZJIT.stats
  keys = %i[side_exit_count exit_patchpoint_no_singleton_class exit_guard_no_singleton_class exit_guard_type_failure
    send_fallback_singleton_class_seen singleton_class_seen_guard_count no_singleton_class_extra_version_count
    invalidation_count compiled_iseq_count]
  line += " " + keys.map { "#{_1}=#{s.key?(_1) ? s[_1] : "n/a"}" }.join(" ")
end
puts line
