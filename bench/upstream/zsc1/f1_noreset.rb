# Like nosingleton.rb, but the Hash reads happen in methods that are too big
# to inline, so compiled callers call them JIT-to-JIT.
class Store
  def initialize = @h = { a: 1, b: 2 }
  def get(k)
    v = @h[k]
    v = @h[:b] if v.nil?
    x = @h.size
    x += 1 if @h.key?(k)
    [v, x].first + helper
  end
end
STORE = Store.new
class Store; def helper = 0; end
def caller_a(k) = STORE.get(k)
def request(define)
  env = {}
  def env.http_accept_language = 1 if define
  1000.times { caller_a(:a) }
  GC.start if ENV["GC_EACH"]
end
define = ARGV[0] == "define"
300.times { request(false) }   # compile with no Hash singleton class yet
3.times do                     # spend three versions on method redefinition, as boot and reloading do
  Store.class_eval { def helper = 0 }
  300.times { request(false) }
end
300.times { request(define) }  # then one singleton class per request
# no reset
100.times { request(define) }
s = RubyVM::ZJIT.stats
puts(define ? "define (400 defining requests, counters over the whole run):" : "no define:")

keys = %i[side_exit_count exit_patchpoint_no_singleton_class nosc_invalidation_count nosc_invalidation_refused_count nosc_respeculation_count nosc_extra_version_count no_singleton_class_extra_version_count send_fallback_singleton_class_seen singleton_class_seen_guard_count exit_guard_no_singleton_class compiled_iseq_count]
puts keys.map { "#{_1}=#{s.key?(_1) ? s[_1] : "n/a"}" }.join(" ")
