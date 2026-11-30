require "action_dispatch"
require "action_dispatch/middleware/cookies"
require "active_support/all"
require "active_support/key_generator"
require "active_support/messages/rotation_configuration"
env = Rack::MockRequest.env_for("http://www.example.com/")
req = ActionDispatch::Request.new(env)
{ "action_dispatch.key_generator" => ActiveSupport::KeyGenerator.new("b" * 64, iterations: 2),
  "action_dispatch.cookies_rotations" => ActiveSupport::Messages::RotationConfiguration.new,
  "action_dispatch.signed_cookie_salt" => "s", "action_dispatch.cookies_serializer" => :json }.each { req.set_header(_1, _2) }
opts = { path: "/old" }
value = Object.new
value.define_singleton_method(:as_json) { |*| opts["secure"] = true; opts["httponly"] = true; "v" }
opts[:value] = value
req.cookie_jar.signed[:c] = opts
resp = ActionDispatch::Response.new
req.cookie_jar.write(resp)
puts resp.get_header("set-cookie").sub(/=[^;]*/, "=SIGNED")
