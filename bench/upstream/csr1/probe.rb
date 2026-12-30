# RequestForgeryProtection in controllers and in plain classes: verdict, events and log line per request.
# RAILS=path/to/rails ruby probe.rb
require "bundler/inline"
gemfile(true, quiet: true) do
  source "https://rubygems.org"
  %w[activesupport actionview actionpack railties activemodel].each { gem _1, path: "#{ENV.fetch("RAILS")}/#{_1}" }
  gem "omniauth-rails_csrf_protection", "2.0.1", require: false
end
require "logger"
require "stringio"
require "action_controller/railtie"
require "omniauth"
require "omniauth/rails_csrf_protection/token_verifier"
ActionController.deprecator.silenced = true
LOG = StringIO.new
ActionController::Base.logger = ActiveSupport::Logger.new(LOG)
EVENTS = []
ActiveSupport::Notifications.subscribe(/csrf_/) do |name, _, _, _, payload|
  EVENTS << [name[/\w+/], payload.slice(:controller, :action, :sec_fetch_site, :message)]
end
Verifier = OmniAuth::RailsCsrfProtection::TokenVerifier
ActionController::Base.allow_forgery_protection = true

module Actions
  def create = head(:ok)
end
class PostsController < ActionController::Base
  include Actions
  protect_from_forgery with: :exception
end
class OverriddenNameController < PostsController
  def action_name = "overridden"
end
class PrivateNameController < PostsController
  private def action_name = "private"
end
class VerifierWithName < Verifier
  def action_name = nil
end
class VerifierWithPrivateName < Verifier
  private def action_name = "request"
end
class VerifierWithMissing < Verifier
  def method_missing(name, ...) = name == :action_name ? "missing" : super
  def respond_to_missing?(name, all = false) = name == :action_name || super
end
TARGETS = [PostsController, OverriddenNameController, PrivateNameController, Class.new(PostsController),
  Verifier, VerifierWithName, VerifierWithPrivateName, VerifierWithMissing, Class.new(Verifier)]
RAW = "railstestrailstestrailstestrails"
SESSION = Base64.urlsafe_encode64(RAW, padding: false)
MASKED = Base64.urlsafe_encode64("a" * 32 + RAW.bytes.map { _1 ^ 97 }.pack("C*"), padding: false)
TOKENS = { "masked" => MASKED, "unmasked" => SESSION, "other" => Base64.urlsafe_encode64(RAW.reverse), "garbage" => "%%%", "none" => nil }

def check(target, label, headers, token, header_token: false)
  EVENTS.clear
  LOG.truncate(0)
  LOG.rewind
  params = token && !header_token ? { authenticity_token: token } : {}
  env = Rack::MockRequest.env_for("/posts", method: "POST", params: params)
  env.merge!("rack.session" => { _csrf_token: SESSION }, "HTTP_HOST" => "example.com", **headers)
  env["HTTP_X_CSRF_TOKEN"] = token if header_token && token
  verdict = begin
    target < ActionController::Base ? target.action(:create).call(env).first : target.new.call(env) && "?" || "accepted"
  rescue => e
    "#{e.class}: #{e.message.lines.first&.strip}"
  end
  name = target.name || "anonymous #{target.superclass.name}"
  puts "#{name} | #{label} | #{verdict}"
  EVENTS.each { |event| puts "    #{event.inspect}" }
  LOG.string.each_line { puts "    log: #{_1}" if _1 =~ /CSRF|Sec-Fetch|Origin/ }
end

strategies = ActionController::Base.respond_to?(:forgery_protection_verification_strategy=) ? %i[header_or_legacy_token header_only] : [nil]
strategies.each do |strategy|
  ([ActionController::Base] + TARGETS.first(4)).each { _1.forgery_protection_verification_strategy = strategy } if strategy
  puts "== #{strategy || "token (8.1)"}"
  TARGETS.each do |target|
    [nil, "none", "same-origin", "cross-site", "bogus"].each do |site|
      headers = site ? { "HTTP_SEC_FETCH_SITE" => site } : {}
      TOKENS.each { |kind, token| check(target, "site #{site.inspect}, #{kind}", headers, token) }
    end
    check(target, "X-CSRF-Token masked", {}, MASKED, header_token: true)
    check(target, "X-CSRF-Token other", {}, TOKENS["other"], header_token: true)
    ActionController::Base.config.forgery_protection_origin_check = true
    { "own" => "http://example.com", "foreign" => "http://evil.example", "null" => "null" }.each do |kind, origin|
      check(target, "origin #{kind}, masked", { "HTTP_ORIGIN" => origin }, MASKED)
    end
    ActionController::Base.config.forgery_protection_origin_check = false
    ActionController::Base.config.per_form_csrf_tokens = true
    check(target, "per-form on, masked", {}, MASKED)
    check(target, "per-form on, other", {}, TOKENS["other"])
    ActionController::Base.config.per_form_csrf_tokens = false
  end
end
