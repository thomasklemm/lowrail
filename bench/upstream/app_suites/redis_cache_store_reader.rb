# RedisCacheStore#redis: which client an app gets and whether the redis gem's commands work on it (Lago's
# ReservationCounter). REDIS_URL=redis://… RAILS=path/to/rails ruby redis_cache_store_reader.rb. Exit 1 if they don't.
require "bundler/inline"
gemfile(true, quiet: true) do
  source "https://rubygems.org"
  gem "activesupport", path: "#{ENV.fetch("RAILS")}/activesupport"
  gem "redis", "5.4.1"
  gem "redis-client", "0.32.0"
end
require "active_support"
require "active_support/cache/redis_cache_store"
key = "lowrail:redis_cache_store_reader"
cache = ActiveSupport::Cache::RedisCacheStore.new(url: ENV.fetch("REDIS_URL"))
failed = cache.redis.then do |client|
  puts "#{ActiveSupport.gem_version}: #{cache.redis.class} yields #{client.class}"
  { set: [key, "1"], get: [key], incrby: [key, 2], exists?: [key], ttl: [key], del: [key] }.reject do |name, args|
    puts "  #{name}: #{client.public_send(name, *args).inspect}"
    true
  rescue NoMethodError => e
    puts "  #{name}: #{e.message}"
  end
end
exit 1 if failed.any?
