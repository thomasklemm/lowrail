ENV["RAILS_ENV"] = ARGV[0] || "production"
require "tmpdir"; require "logger"; require "stringio"; ROOT = Dir.mktmpdir; Dir.mkdir("#{ROOT}/config")
require "action_controller/railtie"; require "action_view/testing/resolvers"; require "action_view/railtie"
LOG = StringIO.new
class App < Rails::Application
  config.root = ROOT; config.eager_load = false; config.secret_key_base = "x"; config.logger = Logger.new(LOG); config.hosts.clear; config.log_level = :info
  config.consider_all_requests_local = false
end
App.initialize!
class XController < ActionController::Base
  layout -> { "l" }
  prepend_view_path ActionView::FixtureResolver.new("x/boom.html.erb" => "<% raise 'kaboom' %>", "x/ni.html.erb" => "<% raise NotImplementedError, 'ni' %>", "x/ok.html.erb" => "ok", "layouts/l.html.erb" => "<html><%= yield %></html>") rescue nil
  def boom = render(stream: true, action: "boom")
  def ni = render(stream: true, action: "ni")
  def plain = render(action: "boom")
end
App.routes.draw { get "boom", to: "x#boom"; get "ni", to: "x#ni"; get "plain", to: "x#plain" }
def go(path)
  LOG.truncate(0); LOG.rewind
  s, h, b = App.call(Rack::MockRequest.env_for("/#{path}", "HTTP_VERSION" => "HTTP/1.1", "SERVER_PROTOCOL" => "HTTP/1.1"))
  out = +""; b.each { |c| out << c }; b.close if b.respond_to?(:close)
  puts "#{path}: status=#{s} body=#{out[0, 90].inspect}"
rescue Exception => e; puts "#{path}: raised #{e.class}"
ensure puts "   log mentions the error: #{LOG.string.match?(/kaboom|NotImpl/)}   lines=#{LOG.string.lines.grep(/kaboom|NotImpl/).first&.strip.inspect}"
end
if ARGV[1] == "sub"
  Rails.error.subscribe(Class.new { def report(e, handled:, severity:, **) = puts("   reported #{e.class} handled=#{handled} severity=#{severity}") }.new)
end
go "plain"; go "boom"; go "ni"
