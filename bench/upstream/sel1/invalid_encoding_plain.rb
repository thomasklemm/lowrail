ENV["PLAIN"] = "1"
src = File.read(File.join(__dir__, "invalid_encoding.rb")).split("puts \"AV").first
eval src
require "action_dispatch"
C.action_methods.to_a.sort.each do |a|
  io = StringIO.new; l = ActiveSupport::Logger.new(io); ActionView::Base.logger = nil
  app = ActionDispatch::DebugExceptions.new(C.action(a))
  env = Rack::MockRequest.env_for("/", "action_dispatch.logger" => l, "action_dispatch.show_exceptions" => :all, "action_dispatch.backtrace_cleaner" => ActiveSupport::BacktraceCleaner.new, "action_dispatch.show_detailed_exceptions" => false, "action_dispatch.debug_exception_log_level" => Logger::FATAL, "action_dispatch.log_rescued_responses" => true)
  r = begin; app.call(env); "ok"; rescue Exception => e; "#{e.class}: #{e.message.b[0,50]}"; end
  puts "%-15s logged=%-5s re-raised %s" % [a, io.string.b.include?("Template::Error ("), r]
end
