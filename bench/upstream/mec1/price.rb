# frozen_string_literal: true

require_relative "../census8/cpu_harness"
require ENV.fetch("CENSUS_CPU_EXT")

RailsCensus.boot("blog")
if RailsCensus.mode == "zjit"
  def RailsCensus.jit_counters
    RubyVM::ZJIT.stats.slice(:compiled_iseq_count, :failed_iseq_count, :compiled_side_exit_count, :invalidation_count, :invalidation_time_ns)
  end
end
$stdout.sync = true
puts JSON.generate([RUBY_DESCRIPTION, RailsCensus.rails_sha, RailsCensus.jit_counters, Digest::SHA256.file(ENV.fetch("BUNDLE_GEMFILE") + ".lock").hexdigest])
ENV["CENSUS_CPU_INTERVAL"] = "536870912"
ENV["CENSUS_REQUESTS"] = "10"
RailsCensus.workloads("blog").each do |op|
  next unless ["GET article", "PATCH article (redirect)"].include?(op.name)
  puts JSON.generate(RailsCensus.cpu_measure(op).except(:sites, :methods))
end

ENV["CENSUS_REQUESTS"] = "100"
def price(name, &run)
  op = RailsCensus::Op.new(name, :control, run)
  puts JSON.generate(RailsCensus.cpu_measure(op, reset: false).except(:sites, :methods))
end

C = ActionDispatch::Cookies
name = Rails.application.config.session_options.fetch(:key)
purpose = "cookie.#{name}"
data = { "session_id" => "a" * 32, "_csrf_token" => "b" * 43 }
req = ActionDispatch::Request.new(Rails.application.env_config.dup)
bare = ActionDispatch::Request.new(req.env.merge(C::ENCRYPTED_SIGNED_COOKIE_SALT => nil))
old = ActiveSupport::KeyGenerator.new(req.secret_key_base, iterations: 1000, hash_digest_class: OpenSSL::Digest::SHA1)
rotations = ActiveSupport::Messages::RotationConfiguration.new
rotations.rotate(:encrypted, old.generate_key(req.authenticated_encrypted_cookie_salt, 32))
extra = ActionDispatch::Request.new(req.env.merge(C::COOKIES_ROTATIONS => rotations, C::COOKIES_SERIALIZER => :hybrid))
seed = C::CookieJar.new(req)
seed.encrypted[name] = { value: data }
seed.signed[:session_token] = 123
message = seed[name]
incoming = { name => message }
legacy = C::CookieJar.new(ActionDispatch::Request.new(req.env.merge(C::GENERATOR_KEY => old)))
legacy.encrypted[name] = { value: data }
obsolete = { name => legacy[name] }
raise unless C::CookieJar.build(extra, obsolete).encrypted[name] == data

price("empty") {}
price("jar") { C::CookieJar.build(req, incoming).encrypted }
price("serializer") { C::CookieJar.build(req, incoming).encrypted.send(:serializer) }
price("setup") { C::CookieJar.build(req, incoming).encrypted.send(:encryptor) }
{ none: bare, default: req, codetriage: extra }.each do |label, request|
  jar = C::CookieJar.build(request, incoming).encrypted
  raise unless jar[name] == data
  puts JSON.generate([label, jar.send(:encryptor).instance_variable_get(:@rotations).size])
  price("#{label}.read") { C::CookieJar.build(request, incoming).encrypted[name] }
  price("#{label}.pair") do
    j = C::CookieJar.build(request, incoming).encrypted
    j[name] = { value: j[name] }
  end
end
price("rotated.read") { C::CookieJar.build(extra, obsolete).encrypted[name] }
price("rotated.pair") do
  j = C::CookieJar.build(extra, obsolete).encrypted
  j[name] = { value: j[name] }
end
signed = { "session_token" => seed[:session_token] }
raise unless C::CookieJar.build(req, signed).signed[:session_token] == 123
price("signed.read") { C::CookieJar.build(req, signed).signed[:session_token] }

# Match the payload length and cipher operations without the envelope or Base64.
key = req.key_generator.generate_key(req.authenticated_encrypted_cookie_salt, 32)
ciphertext, iv, tag = message.split("--").map { Base64.strict_decode64(_1) }
plain = "x" * ciphertext.bytesize
puts JSON.generate([name, message.bytesize, plain.bytesize])
price("gcm.read") do
  c = OpenSSL::Cipher.new("aes-256-gcm")
  c.decrypt
  c.key = key
  c.iv = iv
  c.auth_tag = tag
  c.auth_data = ""
  c.update(ciphertext) << c.final
end
price("gcm.write") do
  c = OpenSSL::Cipher.new("aes-256-gcm")
  c.encrypt
  c.key = key
  c.random_iv
  c.auth_data = ""
  c.update(plain) << c.final
  c.auth_tag(16)
end

# Isolate the actual Rotator with a successful, zero-work reader underneath.
class Reader
  def read_message(message, purpose: nil, on_rotation: nil) = message
end
class Wrapped < Reader
  prepend ActiveSupport::Messages::Rotator
end
{ direct: Reader.new, empty_list: Wrapped.new, fallback: Wrapped.new.fall_back_to(Reader.new) }.each do |label, reader|
  callback = -> { raise }
  price(label) { reader.read_message(message, purpose: purpose, on_rotation: callback) }
end
