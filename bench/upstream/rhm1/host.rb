# what a controller sees after it edits the String request.host returned
require "logger"; require "tmpdir"; ROOT = Dir.mktmpdir; Dir.mkdir("#{ROOT}/config")
require "action_controller/railtie"
class App < Rails::Application
  config.root = ROOT; config.eager_load = false; config.secret_key_base = "x" * 40; config.logger = Logger.new(nil); config.hosts.clear; config.load_defaults 8.1
end
App.initialize!
class XController < ActionController::Base
  def plain = render(plain: about(request.host))
  def strip = render(plain: about(request.host.tap { _1.sub!(/\Awww\./, "") }))
  def port = render(plain: about(request.host << ":3000"))
  def go = (request.host.sub!(/\Awww\./, ""); redirect_to("/a"))
  def about(edited) = "edited=#{edited} host=#{request.host} header=#{request.get_header("HTTP_HOST")} url=#{url_for(action: "plain")} base_url=#{request.base_url}"
end
App.routes.draw { %w[plain strip port go].each { |a| get a, to: "x##{a}" } }
%w[plain strip port go].each { |a| ["www.example.com", "www.example.com:8080"].each { |host|
  s, h, b = App.call(Rack::MockRequest.env_for("http://x/#{a}", "HTTP_HOST" => +host)); out = +""; b.each { out << _1 }; puts "#{a} #{host}: #{s} #{h["location"] || out}" } }
