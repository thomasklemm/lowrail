# frozen_string_literal: true

require_relative "../census/harness"

config = ARGV.fetch(0)
if config == "header"
  require File.expand_path("config/application")
  Rails.application.config.action_controller.forgery_protection_verification_strategy = :header_only
end
app = ENV.fetch("MEC_APP")
RailsCensus.boot(app)
env = Rails.application.env_config
cookies = ActionDispatch::Cookies
case config
when "none"
  env[cookies::ENCRYPTED_SIGNED_COOKIE_SALT] = nil
when "codetriage"
  env[cookies::COOKIES_SERIALIZER] = :hybrid
  old = ActiveSupport::KeyGenerator.new(Rails.application.secret_key_base, iterations: 1000, hash_digest_class: OpenSSL::Digest::SHA1)
  env[cookies::COOKIES_ROTATIONS].rotate(:encrypted, old.generate_key(env[cookies::AUTHENTICATED_ENCRYPTED_COOKIE_SALT], 32))
end

COUNTS = Hash.new(0)
module JarReads
  def parse(name, ...)
    super.tap do |value|
      COUNTS["parse:#{name}"] += 1
      @original = value.deep_dup
    end
  end

  def commit(name, options)
    COUNTS["commit:#{name}"] += 1
    COUNTS["unchanged:#{name}"] += 1 if options[:value] == @original
    super
  end
end
cookies::EncryptedKeyRotatingCookieJar.prepend(JarReads)
cookies::SignedKeyRotatingCookieJar.prepend(JarReads)
trace = TracePoint.new(:call) do |t|
  case t.defined_class.name
  when "ActiveSupport::MessageEncryptor"
    COUNTS[t.method_id] += 1 if %i[decrypt encrypt new_cipher].include?(t.method_id)
  when "ActiveSupport::Messages::Rotator"
    COUNTS["#{t.self.class.name}:#{t.self.instance_variable_get(:@rotations).size}"] += 1 if t.method_id == :read_message
  when "ActiveSupport::MessageVerifier"
    if %i[verified generate].include?(t.method_id)
      source = caller_locations(2, 1).first.path.end_with?("/middleware/cookies.rb") ? "signed" : "other"
      COUNTS["#{source}:#{t.method_id}"] += 1
    end
  when /RequestForgeryProtection::(Session|Cookie)Store/
    COUNTS["csrf:#{$1}:#{t.method_id}"] += 1
  end
end

def count(trace, label, &run)
  2.times do |round|
    COUNTS.clear
    trace.enable { run.call }
    puts JSON.generate([label, round, COUNTS])
    RailsCensus.reset_side_effects
  end
end

puts JSON.generate([RUBY_DESCRIPTION, RailsCensus.rails_sha, app, config, env[cookies::COOKIES_SERIALIZER], env[cookies::COOKIES_ROTATIONS].encrypted.size])
if app == "blog"
  client = RailsCensus::Client.new
  path = "/articles/#{Article.order(:id).first!.id}"
  count(trace, "fresh then returning") { client.get(path) }
end
if config == "header"
  count(trace, "header PATCH") { client.patch(path, params: { article: { title: "Header test" } }, headers: { "HTTP_SEC_FETCH_SITE" => "same-origin" }, expect: 303) }
else
  RailsCensus.workloads(app).each do |op|
    3.times { op.call.call; RailsCensus.reset_side_effects }
    count(trace, op.name, &op.call)
  end
end

exit unless app == "blog"
seed = cookies::CookieJar.new(ActionDispatch::Request.new(old ? env.merge(cookies::GENERATOR_KEY => old) : env))
seed.encrypted[:session] = { value: { "session_id" => "a" * 32 } }
seed.signed[:session_token] = 123
count(trace, "session plus signed token replay") do
  jar = cookies::CookieJar.build(ActionDispatch::Request.new(env.dup), seed.to_h)
  session = jar.encrypted[:session]
  raise unless session && jar.signed[:session_token] == 123
  jar.encrypted[:session] = { value: session }
end unless old
if old
  count(trace, "old session replay") do
    jar = cookies::CookieJar.build(ActionDispatch::Request.new(env.dup), seed.to_h)
    session = jar.encrypted[:session]
    raise unless session && jar[:session] != seed[:session]
    jar.encrypted[:session] = { value: session }
  end
end
