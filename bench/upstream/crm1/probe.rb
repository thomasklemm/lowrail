# ruby -I/path/to/rails/activesupport/lib probe.rb [fixed], with disposable Redis and Memcached
require "active_support/all"
require "redis"

stores = [ActiveSupport::Cache::RedisCacheStore.new, ActiveSupport::Cache::MemCacheStore.new]
if ActiveSupport.version >= Gem::Version.new("8.2.0.alpha")
  ActiveSupport.deprecator.silence { stores << ActiveSupport::Cache::RedisCacheStore.new(redis: Redis.new) }
end
stores.each do |store|
  [false, true].product([:read_multi, :fetch_multi]).each do |warm, method|
    key = SecureRandom.hex
    store.write(key, "7", raw: true)
    store.with_local_cache do
      store.read(key, raw: true) if warm
      result = store.public_send(method, key, raw: true) { raise "miss" }
      result.fetch(key) << "x"
      local = store.read(key, raw: true)
      p [ActiveSupport.version.to_s, store.class.name, warm, method, local]
      raise unless local == "7" || ARGV.first != "fixed"
    end
    raise unless store.read(key, raw: true) == "7"
    store.delete(key)
  end
end
