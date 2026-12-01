# pm3_ips.rb's cases under script/upstream-bench --ips, so every timed report carries the JIT-flat counters.
require "action_controller/railtie"

class App < Rails::Application
  config.load_defaults 8.1
  config.eager_load = true
  config.logger = ActiveSupport::Logger.new(File::NULL)
  config.secret_key_base = "x" * 64
end
App.initialize!

subscriber = ActiveSupport.event_reporter.subscribers.map { it[:subscriber] }.grep(ActionController::LogSubscriber).first
UpstreamBench.report("consumes?") { subscriber.consumes?("action_controller.request_completed") }
UpstreamBench.report("emitting?") { ActiveSupport.event_reporter.emitting?("action_controller.request_completed") }
