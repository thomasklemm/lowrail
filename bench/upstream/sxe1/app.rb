# A booted development app that autoloads a model with a Latin-1 comment next to a syntax error.
require "logger"
require "action_controller/railtie"
require "tmpdir"

ENV["RAILS_ENV"] = "development"
root = Dir.mktmpdir
at_exit { FileUtils.rm_rf(root) }
FileUtils.mkdir_p(["#{root}/app/models", "#{root}/log", "#{root}/public"])
File.write("#{root}/public/500.html", "<h1>Our error page</h1>")
File.binwrite("#{root}/app/models/latin1_city.rb", "class Latin1City\n  # M\xFCnchen\n  def name(\nend\n".b)
File.write("#{root}/app/models/utf8_city.rb", "class Utf8City\n  # München\n  def name(\nend\n")

class SecondError
  def initialize(app) = @app = app
  def call(env) = @app.call(env).tap { $second = env["action_dispatch.exception"] }
end

class App < Rails::Application
  config.load_defaults Rails::VERSION::STRING.to_f
  config.eager_load = false
  config.secret_key_base = "a" * 64
  config.hosts.clear
  config.consider_all_requests_local = true
  config.action_dispatch.show_exceptions = :all
  config.middleware.insert_before ActionDispatch::ShowExceptions, SecondError
end
App.config.root = root
App.initialize!

class CitiesController < ActionController::Base
  def latin1 = Latin1City.new
  def utf8 = Utf8City.new
end
App.routes.draw { %w[utf8 latin1].each { |name| get "/#{name}", to: "cities##{name}" } }

puts "Rails #{Rails.version}, Ruby #{RUBY_VERSION}"
%w[utf8 latin1].each do |name|
  before = File.size("#{root}/log/development.log")
  $second = nil
  status, _, body = App.call(Rack::MockRequest.env_for("/#{name}"))
  html = +""
  body.each { |part| html << part }
  body.close if body.respond_to?(:close)
  log = File.binread("#{root}/log/development.log", nil, before)
  puts "#{name.ljust(7)} status=#{status} page=#{html.include?("Our error page") ? "500.html" : "error details"} original error in log=#{log.include?("SyntaxError")}"
  puts "        second error: #{$second.class}: #{$second.message.scrub.lines.first.to_s.chomp[0, 120]} at #{$second.backtrace&.first.to_s[/[^\/]+$/]}" if $second
end
