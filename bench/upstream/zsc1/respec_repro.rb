# Re-speculation shape: each request first makes a Hash singleton class (with "define"), then calls the methods
# defined so far; one more method joins every five requests, so a fresh ISEQ keeps adding a NoSingletonClass(Hash)
# patch point while older, already-invalidated ISEQs recompile.
METHODS = 40
METHODS.times { |i| eval "def m#{i}(h) = h[:a] + h.fetch(:b) + (h.key?(:c) ? 1 : 0)" }
def request(r, define)
  env = {}
  def env.extra = nil if define
  h = { a: 1, b: 2 }
  (([r / 5 + 1, METHODS].min) - 1).downto(0) { |i| send(:"m#{i}", h) }
  200.times { m0(h) }
end
define = ARGV[0] == "define"
t = Process.clock_gettime(Process::CLOCK_MONOTONIC)
20_000.times { |r| request(r, define) }
el = Process.clock_gettime(Process::CLOCK_MONOTONIC) - t
s = RubyVM::ZJIT.stats
keys = %i[side_exit_count exit_patchpoint_no_singleton_class nosc_invalidation_count nosc_invalidation_refused_count nosc_respeculation_count nosc_extra_version_count no_singleton_class_extra_version_count send_fallback_singleton_class_seen singleton_class_seen_guard_count exit_guard_no_singleton_class compiled_iseq_count]
puts format("%-7s %.3fs ", define ? "define" : "none", el) + keys.map { "#{_1}=#{s.key?(_1) ? s[_1] : "n/a"}" }.join(" ")
