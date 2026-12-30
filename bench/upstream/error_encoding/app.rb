# A booted Rails app on Puma whose pages fail with messages from outside data; results go to stderr.
# ENVIRONMENT=production|development. Logs to Rails' default file, or like a generated production.rb to STDOUT:
#   LOGGER=stdout LOG_FILE=/tmp/out ruby app.rb > /tmp/out
require "logger"
require "action_controller/railtie"
require "json"
require "net/http"
require "puma"
require "puma/server"
require "socket"
require "tmpdir"

ENV["RAILS_ENV"] = ENV.fetch("ENVIRONMENT", "production")
ROOT = Dir.mktmpdir
at_exit { FileUtils.rm_rf(ROOT) }
FileUtils.mkdir_p(["#{ROOT}/public", "#{ROOT}/log"])
File.write("#{ROOT}/public/500.html", "<h1>Our error page</h1>")
LOG = ENV["LOG_FILE"] || "#{ROOT}/log/#{ENV["RAILS_ENV"]}.log"

# Another service, which answers in UTF-8 or Latin-1. Net::HTTP returns either body as binary.
SERVICE = TCPServer.new("127.0.0.1", 0)
Thread.new do
  while (client = SERVICE.accept)
    path = client.gets.split[1]
    nil until client.gets == "\r\n"
    body = +"Ungültige Karte"
    body = body.encode("ISO-8859-1") if path == "/latin1"
    client.write "HTTP/1.1 422 Unprocessable Content\r\nContent-Length: #{body.bytesize}\r\nConnection: close\r\n\r\n", body.b
    client.close
  end
end

class SecondError
  def initialize(app) = @app = app
  def call(env) = @app.call(env).tap { $second = env["action_dispatch.exception"] }
end

class App < Rails::Application
  config.root = ROOT
  config.load_defaults Rails::VERSION::STRING.to_f
  config.eager_load = false
  config.secret_key_base = "a" * 64
  config.hosts.clear
  config.consider_all_requests_local = ENV["RAILS_ENV"] == "development"
  config.action_dispatch.show_exceptions = :all
  if ENV["LOGGER"] == "stdout"
    config.log_tags = [:request_id]
    config.logger = ActiveSupport::TaggedLogging.logger(STDOUT)
  end
  config.middleware.insert_before ActionDispatch::ShowExceptions, SecondError
end

module PaymentsHelper
  def service(path) = Net::HTTP.get(URI("http://127.0.0.1:#{SERVICE.addr[1]}/#{path}"))
  def pay(path) = raise("Payment failed: #{service(path)}")
  def country = raise("Unknown country: #{File.read("#{ROOT}/import.csv", encoding: "UTF-8").chomp}")
end

class PaymentsController < ActionController::Base
  include PaymentsHelper
  helper PaymentsHelper

  PAGES = {
    ascii_error: "<p>Total</p><%= raise 'plain' %>",
    umlaut_error: "<p>Betrag für</p><%= raise 'plain' %>",
    ascii_page_binary_message: "<p>Total</p><%= pay('utf8') %>",
    umlaut_page_binary_message: "<p>Betrag für</p><%= pay('utf8') %>",
    umlaut_page_latin1_message: "<p>Betrag für</p><%= pay('latin1') %>",
    json_latin1: "<p>Total</p><%= JSON.parse(service('latin1')) %>",
    file_latin1: "<p>Total</p><%= country %>",
  }

  PAGES.each { |name, source| define_method(name) { render inline: source } }

  def controller_binary_message = pay("utf8")
  def controller_file_latin1 = country
  def controller_wrapped
    pay("utf8")
  rescue => e
    raise "Zahlung für Bestellung fehlgeschlagen"
  end
end

File.binwrite("#{ROOT}/import.csv", "M\xFCnchen\n".b)
actions = PaymentsController::PAGES.keys + %i[controller_binary_message controller_file_latin1 controller_wrapped]
App.initialize!
App.routes.draw { actions.each { |name| get "/#{name}", to: "payments##{name}" } }

server_log = StringIO.new
STDOUT.sync = true # so that each line is in the file when it is read below
server = Puma::Server.new(App, nil, { log_writer: Puma::LogWriter.new(server_log, server_log), environment: "production" })
port = server.add_tcp_listener("127.0.0.1", 0).addr[1]
server.run

$stderr.puts "Rails #{Rails.version} #{Rails.env} #{ENV["LOGGER"] || "default log file"}"
actions.each do |name|
  [["text/html", "html"], ["application/json", "json"]].first(ENV["JSON"] ? 2 : 1).each do |accept, label|
    before = File.size(LOG)
    server_log.truncate(0)
    server_log.rewind
    response = Net::HTTP.get_response(URI("http://127.0.0.1:#{port}/#{name}"), { "Accept" => accept })
    log = File.binread(LOG, nil, before) || ""
    $stderr.puts log.gsub(/^/, "    | ").scrub("?").lines.first(ENV["DUMP"].to_i) if ENV["DUMP"]
    original = log.match?(/^.*\(.*(plain|Payment failed|Unknown country|expected|unexpected|Zahlung)/n)
    shown = response.body.b
    page = shown.include?("Our error page") ? "500.html" : shown.empty? ? "empty" : shown.match?(/plain|Payment failed|Unknown country|unexpected|Zahlung/n) ? "error details" : "other: #{shown[0, 60].inspect}"
    error = $second && !$second.message.b.match?(/plain|Payment failed|Unknown country|unexpected|Zahlung/n) ? "#{$second.class}: #{$second.message.lines.first&.chomp}" : "-"
    $stderr.puts "%-28s %-4s %s page=%-13s logged=%-5s second error=%s" % [name, label, response.code, page, original, error]
    $second = nil
  end
end
server.stop(true)
