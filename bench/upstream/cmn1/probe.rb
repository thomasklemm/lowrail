# ruby -I/path/to/rails/activesupport/lib probe.rb [fixed], with disposable Redis and Memcached
require "active_support/all"
require "redis"

Key = Struct.new(:cache_key, :cache_version)
stores = [ActiveSupport::Cache::RedisCacheStore.new, ActiveSupport::Cache::MemCacheStore.new]
if ActiveSupport.version >= Gem::Version.new("8.2.0.alpha")
  ActiveSupport.deprecator.silence { stores << ActiveSupport::Cache::RedisCacheStore.new(redis: Redis.new) }
end

stores.each do |store|
  prefix = SecureRandom.hex
  name = prefix.to_sym
  store.with_local_cache do
    store.write(prefix, 42)
    result = store.fetch_multi(prefix, name) { :miss }
    p [ActiveSupport.version.to_s, store.class.name, result.values, store.read(prefix)]
  end
  if ARGV.first == "fixed"
    raise unless store.read(prefix) == 42
    [nil, false, [1]].each do |value|
      store.write(prefix, value)
      names = [name, [prefix].freeze, prefix.freeze, Key.new(prefix, nil)]
      hits = store.read_multi(*names)
      raise unless hits.keys == names && hits.values == [value] * names.size
      raise if value && hits[name].equal?(hits[prefix])
      store.with_local_cache do
        raise unless store.fetch_multi(*names.reverse) { raise }.keys == names.reverse
      end
    end
    a, b = %w[one two].map { |v| Key.new(prefix, v).freeze }
    store.write(a, 17)
    raise unless store.read_multi(a, b) == { a => 17 } && store.read_multi(b, a) == { a => 17 }
  end

  store.delete(prefix)
  misses = []
  store.fetch_multi(prefix, name) { |key| misses << key; 1 }
  raise unless misses == [prefix, name]

  # The mutable buffer control compares the two 8.2 trees; 8.1 Redis already loses the first key.
  next if ActiveSupport.version < Gem::Version.new("8.2.0.alpha")
  buffer = +""
  objects = [3, 7].map do |id|
    key = "#{prefix}/#{id}"
    store.write(key, id)
    Object.new.tap { |o| o.define_singleton_method(:cache_key) { buffer.replace(key) } }
  end
  raise unless store.read_multi(*objects).values == [3, 7]
  raise unless store.read_multi(*objects.reverse).values == [7, 3]
end
