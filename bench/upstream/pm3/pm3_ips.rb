# RAILS=path/to/rails ruby --yjit pm3_ips.rb
require "bundler/inline"
gemfile do
  source "https://rubygems.org"
  gem "rails", path: ENV.fetch("RAILS")
  gem "benchmark-ips"
end
require "action_controller/railtie"

class App < Rails::Application
  config.load_defaults 8.1
  config.eager_load = true
  config.logger = ActiveSupport::Logger.new(File::NULL)
  config.secret_key_base = "x" * 64
end
App.initialize!

subscriber = ActiveSupport.event_reporter.subscribers.map { it[:subscriber] }.grep(ActionController::LogSubscriber).first
Benchmark.ips do |x|
  x.report("consumes?") { subscriber.consumes?("action_controller.request_completed") }
  x.report("emitting?") { ActiveSupport.event_reporter.emitting?("action_controller.request_completed") }
end
