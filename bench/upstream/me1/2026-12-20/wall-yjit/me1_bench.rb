# frozen_string_literal: true

require "active_support/all"
require "active_support/messages/rotation_configuration"
require "action_dispatch"
require "action_dispatch/middleware/cookies"

secret = "a" * 32
sign_secret = "b" * 64
payload = { "session_id" => "abc123", "user_id" => 42, "_csrf_token" => "x" * 43 }

gcm = ActiveSupport::MessageEncryptor.new(secret, cipher: "aes-256-gcm", serializer: JSON)
cbc = ActiveSupport::MessageEncryptor.new(secret, sign_secret, cipher: "aes-256-cbc", serializer: JSON)
gcm_msg = gcm.encrypt_and_sign(payload)
cbc_msg = cbc.encrypt_and_sign(payload)

kg = ActiveSupport::CachingKeyGenerator.new(ActiveSupport::KeyGenerator.new("secret_key_base" * 4, iterations: 1000))
rot = ActiveSupport::Messages::RotationConfiguration.new

cookie_env = {
  "REQUEST_METHOD" => "GET",
  "PATH_INFO" => "/",
  "HTTP_HOST" => "example.com",
  "action_dispatch.secret_key_base" => "secret_key_base" * 4,
  "action_dispatch.key_generator" => kg,
  "action_dispatch.signed_cookie_salt" => "signed cookie",
  "action_dispatch.encrypted_cookie_salt" => "encrypted cookie",
  "action_dispatch.encrypted_signed_cookie_salt" => "signed encrypted cookie",
  "action_dispatch.authenticated_encrypted_cookie_salt" => "authenticated encrypted cookie",
  "action_dispatch.use_authenticated_cookie_encryption" => true,
  "action_dispatch.cookies_serializer" => :json,
  "action_dispatch.cookies_rotations" => rot,
  "action_dispatch.use_cookies_with_metadata" => true,
}.freeze

cookie_val = begin
  req0 = ActionDispatch::Request.new(cookie_env.dup)
  jar0 = ActionDispatch::Cookies::CookieJar.build(req0, {})
  jar0.encrypted["_app_session"] = { value: payload }
  resp0 = Rack::Response.new
  jar0.write(resp0)
  Array(resp0.headers["set-cookie"]).first.split(";").first
end

req_env = cookie_env.merge("HTTP_COOKIE" => cookie_val).freeze
ActionDispatch::Cookies::CookieJar.build(ActionDispatch::Request.new(req_env.dup), { "_app_session" => cookie_val.split("=", 2).last }).encrypted["_app_session"]

UpstreamBench.report("encrypt_and_sign (aes-256-gcm)") { gcm.encrypt_and_sign(payload) }
UpstreamBench.report("decrypt_and_verify (aes-256-gcm)") { gcm.decrypt_and_verify(gcm_msg) }
UpstreamBench.report("encrypt_and_sign (aes-256-cbc)") { cbc.encrypt_and_sign(payload) }
UpstreamBench.report("decrypt_and_verify (aes-256-cbc)") { cbc.decrypt_and_verify(cbc_msg) }
UpstreamBench.report("new + 1 encrypt_and_sign (aes-256-gcm)") do
  ActiveSupport::MessageEncryptor.new(secret, cipher: "aes-256-gcm", serializer: JSON).encrypt_and_sign(payload)
end
UpstreamBench.report("new + 1 decrypt_and_verify (aes-256-gcm)") do
  ActiveSupport::MessageEncryptor.new(secret, cipher: "aes-256-gcm", serializer: JSON).decrypt_and_verify(gcm_msg)
end
UpstreamBench.report("new + 1 decrypt + 1 encrypt (aes-256-gcm)") do
  e = ActiveSupport::MessageEncryptor.new(secret, cipher: "aes-256-gcm", serializer: JSON)
  e.decrypt_and_verify(gcm_msg)
  e.encrypt_and_sign(payload)
end
UpstreamBench.report("decrypt_and_verify invalid format (aes-256-gcm)") do
  gcm.decrypt_and_verify("not--valid--msg")
rescue ActiveSupport::MessageEncryptor::InvalidMessage
  nil
end
UpstreamBench.report("encrypted cookie jar: read + write (current cookies.rb)") do
  req = ActionDispatch::Request.new(req_env.dup)
  jar = ActionDispatch::Cookies::CookieJar.build(req, req.cookies)
  val = jar.encrypted["_app_session"]
  jar.encrypted["_app_session"] = { value: val }
end
