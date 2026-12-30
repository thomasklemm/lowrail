# Which exception a booted app shows, logs and reports, for errors in a controller and in a template.
# RELOAD=0 turns reloading off, API=1 answers JSON, EDITOR_URL=1 configures an editor, HTML4=1 uses the HTML 4
# sanitizer, PRODUCTION=1 hides the details.
require "logger"; require "action_controller/railtie"; require "tmpdir"
ENV["RAILS_ENV"] = "development"; ENV.delete("EDITOR"); ENV["RAILS_EDITOR"] = "code" if ENV["EDITOR_URL"]
root = Dir.mktmpdir; at_exit { FileUtils.rm_rf(root) }
FileUtils.mkdir_p(["#{root}/app/models", "#{root}/app/views/cities", "#{root}/log", "#{root}/public"])
OWN_PAGE = "<h1>Our error page</h1>"
File.write("#{root}/public/500.html", OWN_PAGE)

# Each action loads its own broken file, because a failed autoload changes what the next one raises.
CITY = { utf8: "ü".b, latin1: "\xFC".b }
broken = ->(name, city) { "class #{name.camelize}\n  # M".b + CITY[city] + "nchen\n  def name(\nend\n".b }
formats = ENV["API"] ? { json: { "HTTP_ACCEPT" => "application/json" } } : { html: {}, xhr: { "HTTP_X_REQUESTED_WITH" => "XMLHttpRequest" } }
code = { "invalid" => 'raise("bad \xFF")', "binary" => 'raise("M\xC3\xBCnchen".b)', "binary_route" => 'raise(ActionController::RoutingError, "M\xC3\xBCnchen".b)', "plain_route" => 'raise(ActionController::RoutingError, "plain")', "plain" => 'raise("plain")' }
CITY.each_key do |city|
  formats.each_key do |format|
    ["", "view_"].each { |place| name = "#{place}#{city}_#{format}"; File.binwrite("#{root}/app/models/#{name}.rb", broken[name, city]) }
  end
  File.binwrite("#{root}/#{city}.txt", broken["evaluated", city])
  code["load_#{city}"] = nil
  code["eval_#{city}"] = "eval(File.read(Rails.root.join('#{city}.txt')))"
end

class SecondError
  def initialize(app) = @app = app
  def call(env) = @app.call(env).tap { $second = env["action_dispatch.exception"] }
end
class Subscriber
  def report(error, **) = $reported << error.class.name
end
class App < Rails::Application
  config.load_defaults Rails::VERSION::STRING.to_f
  config.eager_load = false; config.enable_reloading = ENV["RELOAD"] != "0"; config.secret_key_base = "a" * 64; config.hosts.clear
  config.consider_all_requests_local = !ENV["PRODUCTION"]; config.action_dispatch.show_exceptions = :all
  config.action_view.erb_implementation = :erubi if Rails::VERSION::STRING >= "8.2"
  config.action_view.sanitizer_vendor = Rails::HTML4::Sanitizer if ENV["HTML4"]
  config.debug_exception_response_format = :api if ENV["API"]
end
App.config.root = root; App.initialize!
Rails.error.subscribe(Subscriber.new)

class CitiesController < ActionController::Base; end
paths = code.flat_map do |name, body|
  ["", "view_"].flat_map do |place|
    formats.map do |format, env|
      action = "#{place}#{name}_#{format}"
      source = body || "#{place}#{name.delete_prefix("load_")}_#{format}".camelize
      if place.empty?
        CitiesController.class_eval "def #{action} = #{source}"
      else
        File.write("#{root}/app/views/cities/#{action}.html.erb", "<%= #{source} %>")
        CitiesController.define_method(action) { render action, formats: [:html] }
      end
      [action, "#{place}#{name}", format, env]
    end
  end
end
App.routes.draw { paths.each { |action,| get "/#{action}", to: "cities##{action}" } }

puts "Rails #{Rails.version}, Ruby #{RUBY_VERSION}, reloading #{ENV["RELOAD"] != "0"}"
paths.each do |action, name, format, env|
  before = File.size("#{root}/log/development.log"); $second = nil; $reported = []
  begin
    _, _, body = App.call(Rack::MockRequest.env_for("/#{action}", env))
    html = +"".b; body.each { |part| html << part.b }; body.close if body.respond_to?(:close)
    html = html.force_encoding("UTF-8").scrub
    page =
      if html == OWN_PAGE || html.start_with?("500 Internal") || html.match?(/\A\{"status":500,"error":"[^"]*"\}\z/) then "public 500"
      elsif html.match?(/<h1>\s*Routing Error/) then "RoutingError"
      elsif format == :html then html[%r{<h1>\s*([\w:]+)}, 1]
      elsif format == :json then html[/"exception":"#\\u003c([\w:]+)/, 1] || html[/"exception":"#<([\w:]+)/, 1]
      else html[/\A\s*([\w:]+)/, 1]
      end || "unknown: #{html[0, 60].inspect}"
  rescue Exception => error
    $second = error; page = "RAISES"
  end
  log = File.binread("#{root}/log/development.log", nil, before).force_encoding("UTF-8").scrub
  logged = log[/^([A-Z][\w:]*) \(/, 1] || "nothing"
  second = " | #{$second.class}: #{$second.message.scrub.lines.first.to_s.strip[0, 50]} at #{$second.backtrace&.first.to_s.scrub[/[^\/]+$/].to_s[/\A[^ ]+/]}" if ["public 500", "RAISES"].include?(page) && $second
  puts "#{name.ljust(16)} #{format.to_s.ljust(4)} page=#{page} log=#{logged} reported=#{$reported.join(",")}#{second}"
end
