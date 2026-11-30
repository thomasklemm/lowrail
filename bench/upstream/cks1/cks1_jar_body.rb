# CKS1 body numbers (script/upstream-bench): one cookie write through a chained jar on a fresh request of a minimal
# Rails app, as the cookie session store and controllers write them. Each call builds the request and its jar.
require "rails"
require "action_controller/railtie"
require "rack/mock"

class CookieJarBenchApp < Rails::Application
  config.load_defaults Rails::VERSION::STRING.to_f
  config.root = __dir__
  config.eager_load = false
  config.logger = Logger.new(nil)
  config.secret_key_base = "x" * 64
  config.hosts.clear
end
CookieJarBenchApp.initialize!

env = Rack::MockRequest.env_for("http://example.com/").merge(CookieJarBenchApp.env_config)
session_options = { path: "/", domain: nil, expire_after: nil, secure: false, httponly: true, partitioned: nil,
  defer: false, renew: false }
session_data = { "session_id" => "2b0f8c3a9d4e5f60718293a4b5c6d7e8", "_csrf_token" => "q" * 43, "visits" => 3 }

UpstreamBench.report("session cookie (encrypted)") do
  ActionDispatch::Request.new(env.dup).cookie_jar.signed_or_encrypted["_app_session"] =
    session_options.merge(value: session_data)
end
UpstreamBench.report("cookies.signed[]= with options") do
  ActionDispatch::Request.new(env.dup).cookie_jar.signed[:remember_token] = { value: "4f1c2a", expires: 2.weeks, httponly: true }
end
UpstreamBench.report("cookies.permanent.signed[]=") do
  ActionDispatch::Request.new(env.dup).cookie_jar.permanent.signed[:remember_token] = "4f1c2a"
end
