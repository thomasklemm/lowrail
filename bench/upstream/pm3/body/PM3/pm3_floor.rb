# frozen_string_literal: true

# PM3 on the request-floor app (bench/upstream/request_floor): whole requests through Rails.application.call,
# production config as generated (logging at info to STDOUT, which goes to /dev/null, sync as under Puma), booted
# from each side's app copy (its Gemfile points at that side's Rails tree), plus the two gate calls per request.
# Run with --gems "".
tree = ENV.fetch("UPSTREAM_BENCH_TREE")
Dir.chdir(tree)
ENV.update("RAILS_ENV" => "production", "RACK_ENV" => "production", "SECRET_KEY_BASE_DUMMY" => "1",
  "BUNDLE_GEMFILE" => File.join(tree, "Gemfile"))
ENV.delete("RAILS_LOG_LEVEL")
$stdout = STDOUT.dup
STDOUT.reopen(File::NULL, "w")
STDOUT.sync = true
require "bundler/setup"
require File.join(tree, "config/application")
Rails.application.config.yjit = !!(defined?(RubyVM::YJIT) && RubyVM::YJIT.enabled?)
require File.join(tree, "config/environment")
require "rack/mock"

app = Rails.application
[["GET /ok", "/ok"], ["GET /items/42", "/items/42"]].each do |name, path|
  template = Rack::MockRequest.env_for("http://localhost#{path}", "REMOTE_ADDR" => "127.0.0.1",
    "HTTP_HOST" => "localhost", "HTTP_USER_AGENT" => "k6/1.0 (https://k6.io/)", "HTTP_ACCEPT" => "*/*")
  UpstreamBench.report(name) do
    status, _headers, body = app.call(template.dup)
    raise "#{name}: HTTP #{status}" unless status == 200
    body.each { }
    body.close if body.respond_to?(:close)
  end
end

subscriber = ActiveSupport.event_reporter.subscribers.map { _1[:subscriber] }.grep(ActionController::LogSubscriber).first or raise "no subscriber"
UpstreamBench.report("ActionController::LogSubscriber#consumes?") { subscriber.consumes?("action_controller.request_completed") }
UpstreamBench.report("EventReporter#emitting?") { ActiveSupport.event_reporter.emitting?("action_controller.request_completed") }
