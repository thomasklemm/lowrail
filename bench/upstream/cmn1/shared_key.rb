# ruby -I/path/to/rails/activesupport/lib shared_key.rb [fixed]
require "redis"
require "active_support/all"

class Card
  def initialize(id) = @id = id
  def cache_key = "cards/#{@id}"
end

url = "redis://127.0.0.1:6399/0"
stores = {
  redis: ActiveSupport::Cache::RedisCacheStore.new(url: url),
  redis_option: ActiveSupport.deprecator.silence { ActiveSupport::Cache::RedisCacheStore.new(redis: Redis.new(url: url)) },
  memcached: ActiveSupport::Cache::MemCacheStore.new("127.0.0.1:11299")
}

stores.each do |name, store|
  [:none, :cold, :warm].each do |mode|
    id = SecureRandom.hex
    first, second = Card.new(id), Card.new(id)
    raise unless store.write(first, "html")
    fetch = proc do
      raise "warmup failed" if mode == :warm && store.read(first) != "html"
      store.fetch_multi(first, second) { "miss" }
    end
    result = mode == :none ? fetch.call : store.with_local_cache(&fetch)
    stored = store.read(first)
    p [ActiveSupport.version.to_s, name, mode, result.values, stored]
    store.delete(first)
    if ARGV.first == "fixed"
      raise unless result == { first => "html", second => "html" } && stored == "html"
    end
  end
end
