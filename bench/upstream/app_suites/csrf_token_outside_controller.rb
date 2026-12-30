# omniauth-rails_csrf_protection 2.0.1 with a valid token and no Sec-Fetch-Site header: is the request accepted?
# RAILS=path/to/rails ruby csrf_token_outside_controller.rb. Exit 1 if it isn't.
require "bundler/inline"
gemfile(true, quiet: true) do
  source "https://rubygems.org"
  %w[activesupport actionview actionpack railties activemodel].each { gem _1, path: "#{ENV.fetch("RAILS")}/#{_1}" }
  gem "omniauth-rails_csrf_protection", "2.0.1", require: false
end
require "logger"
require "action_controller/railtie"
require "omniauth"
require "omniauth/rails_csrf_protection/token_verifier"
config = ActionController::Base.config
config.allow_forgery_protection = true
if ActionController::Base.respond_to?(:forgery_protection_verification_strategy=)
  # f5a1915f1d called the token fallback :token_fallback and defaulted to :fetch_metadata.
  ActionController::Base.forgery_protection_verification_strategy =
    config.forgery_protection_verification_strategy == :fetch_metadata ? :token_fallback : :header_or_legacy_token
end
class PagesController < ActionController::Base
  def token = render(plain: form_authenticity_token)
end
session = {}
base = { "rack.session" => session, "action_dispatch.key_generator" => nil, "HTTP_HOST" => "example.com" }
page = Rack::MockRequest.env_for("/token", base)
_, _, body = PagesController.action(:token).call(page)
ActionDispatch::Request.new(page).commit_csrf_token # what the session middleware does
token = +""
body.each { token << _1 }
[["no header", {}], ["none", { "HTTP_SEC_FETCH_SITE" => "none" }], ["same-origin", { "HTTP_SEC_FETCH_SITE" => "same-origin" }]].map { |label, headers|
  env = Rack::MockRequest.env_for("/auth/developer", base.merge(headers).merge(method: "POST", params: { authenticity_token: token }))
  begin
    OmniAuth::RailsCsrfProtection::TokenVerifier.new.call(env)
    puts "#{ActionPack.version}, #{label}: accepted"
    true
  rescue => e
    puts "#{ActionPack.version}, #{label}: #{e.class}: #{e.message.lines.first}"
  end
}.all? or exit 1
