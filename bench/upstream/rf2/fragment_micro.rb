# One read_fragment notification through the floor app's subscribers, logging as generated (:info), with
# enable_fragment_cache_logging at its default (false), so no subscriber consumes action_controller.fragment_cache.
# ruby fragment_micro.rb APP_DIR: objects per notification, then thread-CPU ns per notification (min of 7 windows).
app_dir = ARGV.fetch(0)
ENV.update("RAILS_ENV" => "production", "SECRET_KEY_BASE_DUMMY" => "1")
$out = STDOUT.dup
STDOUT.reopen(File::NULL, "w"); STDOUT.sync = true
require File.join(app_dir, "config/environment")
payload = { key: "views/posts/1-20261201/abc123", path: nil }
call = proc { ActiveSupport::Notifications.instrument("read_fragment.action_controller", payload) { } }
20_000.times(&call)
GC.disable
a0 = GC.stat(:total_allocated_objects); 10_000.times(&call); objs = (GC.stat(:total_allocated_objects) - a0) / 10_000.0
ns = 7.times.map { t0 = Process.clock_gettime(Process::CLOCK_THREAD_CPUTIME_ID); 20_000.times(&call); (Process.clock_gettime(Process::CLOCK_THREAD_CPUTIME_ID) - t0) / 20_000 * 1e9 }.min
$out.puts format("%s %s objects %.2f ns %.0f", File.basename(app_dir), RubyVM::YJIT.enabled? ? "yjit" : "interp", objs, ns)
