require "action_controller"
require "stringio"

class OrdersController < ActionController::Base
  protect_from_forgery with: :exception

  def create
    head :ok
  end

  def show
    render js: "1"
  end
end

out = StringIO.new
logger = ActiveSupport::Logger.new(out)
logger.level = Logger::WARN
ActionController::Base.logger = ActionController::LogSubscriber.logger = logger
events = []
ActiveSupport::Notifications.subscribe(/csrf_.*\.action_controller/) { |event| events << event.name.split(".").first }
if ENV["OBSERVER"]
  observer = Object.new
  observer.define_singleton_method(:emit) { |event| events << event[:name] if event[:name].to_s.include?("csrf_") }
  ActiveSupport.event_reporter.subscribe(observer)
end

[true, false].product([false, true]).each do |base, local|
  ActionController::Base.log_warning_on_csrf_failure = base
  OrdersController.log_warning_on_csrf_failure = local
  { create: "POST", show: "GET" }.each do |action, verb|
    events.clear
    out.truncate(0)
    out.rewind
    begin
      OrdersController.action(action).call(Rack::MockRequest.env_for("https://example.org/", method: verb, "rack.session" => {}))
      abort "expected a blocked request"
    rescue ActionController::InvalidAuthenticityToken, ActionController::InvalidCrossOriginRequest => e
      puts "base=#{base} controller=#{local} #{verb} #{e.class} warnings=#{out.string.lines.size} events=#{events.join(',')}"
    end
  end
end
