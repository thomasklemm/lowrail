# frozen_string_literal: true

# Rackup for TD1: the app's own config.ru, wrapped in the TD1 probe.
require_relative "probe"
# The JIT is chosen on the command line only (interp, --yjit, --zjit). Rails 7.2+
# defaults (config.yjit) would otherwise enable YJIT after boot in every mode,
# as the census harness also prevents.
require File.expand_path("config/application", Dir.pwd)
Rails.application.config.yjit = false
inner = Rack::Builder.parse_file(File.expand_path("config.ru", Dir.pwd))
inner = inner.first if inner.is_a?(Array) # Rack 2 returns [app, options]
# One load generator from one IP and a few tokens would trip the apps' request
# throttles. Raise their limits instead of disabling Rack::Attack, so each
# request still does the throttle bookkeeping a live instance does.
if defined?(Rack::Attack)
  Rack::Attack.throttles.each_value { |t| t.instance_variable_set(:@limit, 1_000_000_000) }
end
# Mastodon's own per-account posting limit (300 statuses per 3 hours), the
# same way: the limit is raised, the Redis counting stays.
if defined?(RateLimiter) && RateLimiter.const_defined?(:FAMILIES)
  RateLimiter.prepend(Module.new do
    def initialize(...)
      super
      @limit = 1_000_000_000
    end
  end)
end
# Interventions (run.sh --env): cache entries stored uncompressed, so no Zlib call releases the GVL; logging off.
Rails.cache.options[:compress] = false if ENV["TD1_CACHE_COMPRESS"] == "0" && Rails.cache.respond_to?(:options)
if ENV["TD1_LOG"] == "fatal"
  Rails.logger.level = :fatal
  ActiveRecord::Base.logger = nil
  Lograge.logger.level = :fatal if defined?(Lograge) && Lograge.logger
end
# http_accept_language's middleware defines a singleton method on every request's env Hash; this keeps the env key only.
if ENV["TD1_HAL_NOSINGLETON"] == "1" && defined?(HttpAcceptLanguage::Middleware)
  HttpAcceptLanguage::Middleware.prepend(Module.new do
    def call(env)
      env["http_accept_language.parser"] = HttpAcceptLanguage::Parser.new(env["HTTP_ACCEPT_LANGUAGE"])
      @app.call(env)
    end
  end)
end
TD1.install!
run TD1::Middleware.new(inner)
