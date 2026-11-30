# CKS1 body numbers (script/upstream-bench): whole requests through a minimal Rails app with the default cookie
# session store. "session write" changes the session, so the store writes the encrypted session cookie;
# "signed cookie write" sets a signed cookie with options. Each call sends the session cookie of an earlier request.
require "rails"
require "action_controller/railtie"
require "rack/mock"

class CookieBenchApp < Rails::Application
  config.load_defaults Rails::VERSION::STRING.to_f
  config.root = __dir__
  config.eager_load = false
  config.logger = Logger.new(nil)
  config.secret_key_base = "x" * 64
  config.hosts.clear
  config.session_store :cookie_store, key: "_bench_session"
  routes.append do
    get "/visit" => "visits#visit"
    get "/remember" => "visits#remember"
  end
end

CookieBenchApp.initialize!

class VisitsController < ActionController::Base
  def visit
    session[:visits] = session[:visits].to_i + 1
    head :ok
  end

  def remember
    cookies.signed[:remember_token] = { value: "4f1c2a", expires: 2.weeks, httponly: true }
    head :ok
  end
end
app = CookieBenchApp

first = app.call(Rack::MockRequest.env_for("http://example.com/visit"))
session_cookie = Array(first[1]["set-cookie"]).join("\n")[/_bench_session=[^;]+/] or raise "no session cookie"
check = app.call(Rack::MockRequest.env_for("http://example.com/visit", "HTTP_COOKIE" => session_cookie))
raise "session not rewritten" unless Array(check[1]["set-cookie"]).join.include?("_bench_session=")
check = app.call(Rack::MockRequest.env_for("http://example.com/remember", "HTTP_COOKIE" => session_cookie))
raise "signed cookie not set" unless Array(check[1]["set-cookie"]).join.include?("remember_token=")

UpstreamBench.report("session write") do
  app.call(Rack::MockRequest.env_for("http://example.com/visit", "HTTP_COOKIE" => session_cookie))
end
UpstreamBench.report("signed cookie write") do
  app.call(Rack::MockRequest.env_for("http://example.com/remember", "HTTP_COOKIE" => session_cookie))
end
