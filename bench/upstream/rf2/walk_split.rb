ENV.update("RAILS_ENV"=>"production","SECRET_KEY_BASE_DUMMY"=>"1")
$out = STDOUT.dup
STDOUT.reopen(File::NULL, "w"); STDOUT.sync = true
require File.join(ARGV[0], "config/environment")
er = ActiveSupport.event_reporter
subs = er.subscribers
ac = subs.find { _1[:subscriber].is_a?(ActionController::LogSubscriber) }[:subscriber]
name = "action_controller.request_completed"
ev = { name: name }
def t(n) = (t0 = Process.clock_gettime(Process::CLOCK_THREAD_CPUTIME_ID); n.times { yield }; (Process.clock_gettime(Process::CLOCK_THREAD_CPUTIME_ID)-t0)/n*1e9)
3.times do
  $out.puts format("emitting? %4.0fns  filters only %4.0fns  ac.consumes? %4.0fns  logger %4.0fns  info? %4.0fns",
    t(200000) { er.emitting?(name) }, t(200000) { subs.each { |s| s[:filter].call(ev) } }, t(200000) { ac.consumes?(name) },
    t(200000) { ac.logger }, (l = ac.logger; t(200000) { l.info? }))
end
