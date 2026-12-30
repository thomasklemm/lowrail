# Run with disposable Redis on 6399 and Memcached on 11299.
require "active_support/all"
require "redis"
require "tmpdir"

Card = Struct.new(:cache_key, :title)
url = "redis://127.0.0.1:6399/0"
Dir.mktmpdir do |path|
  stores = {
    memory: ActiveSupport::Cache::MemoryStore.new,
    file: ActiveSupport::Cache::FileStore.new(path),
    null: ActiveSupport::Cache::NullStore.new,
    redis: ActiveSupport::Cache::RedisCacheStore.new(url: url),
    redis_option: ActiveSupport.deprecator.silence { ActiveSupport::Cache::RedisCacheStore.new(redis: Redis.new(url: url)) },
    memcached: ActiveSupport::Cache::MemCacheStore.new("127.0.0.1:11299")
  }
  stores.each do |name, store|
    check = proc do |local|
      key = SecureRandom.hex
      a, b = %w[first last].map { |title| Card.new(key, title) }
      store.write_multi({ a => a.title, b => b.title })
      singles = [store.read(a), store.read(b)]
      reads = store.read_multi(a, b)
      misses = []
      fetched = store.fetch_multi(a, b) { |card| misses << card.title; "miss" }
      deleted = store.delete_multi([a, b])
      after = [store.read(a), store.read(b)]
      p [name, local, singles, reads.values, misses, fetched.values, deleted, after]
      raise unless store.delete_multi([a, b]) == 0
      raise unless after == [nil, nil] if ActiveSupport.version >= Gem::Version.new("8.2.0.alpha")
      raise unless deleted == (name == :null ? 0 : 1)
      if name == :null && !local
        raise unless singles == [nil, nil] && reads.empty? && misses == %w[first last]
      else
        raise unless singles == %w[last last]
        if ARGV.first == "fixed" || [:memory, :file, :null].include?(name)
          raise unless reads == { a => "last", b => "last" } && fetched == reads && misses.empty?
        end
      end
    end
    check.call(false)
    store.with_local_cache { check.call(true) } if store.respond_to?(:with_local_cache)
  end
end
