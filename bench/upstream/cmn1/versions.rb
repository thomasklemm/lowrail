# Run with Rails' Active Record, Active Model and Active Support lib directories on the load path.
require "active_record"
require "active_support/all"
require "redis"

ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Base.connection.create_table(:cards) { |t| t.string :title; t.timestamps }
class Card < ActiveRecord::Base
  self.cache_versioning = true
end

old = Card.create!(title: "old", updated_at: 1.day.ago)
current = Card.find(old.id)
current.update!(title: "new")
raise unless old.eql?(current) && old.cache_key == current.cache_key && old.cache_version != current.cache_version

url = "redis://127.0.0.1:6399/0"
stores = [ActiveSupport::Cache::RedisCacheStore.new(url: url), ActiveSupport::Cache::MemCacheStore.new("127.0.0.1:11299")]
ActiveSupport.deprecator.silence { stores << ActiveSupport::Cache::RedisCacheStore.new(redis: Redis.new(url: url)) }
if ARGV.first == "cold"
  (stores + [ActiveSupport::Cache::MemoryStore.new]).each do |store|
    options = { namespace: SecureRandom.hex }
    store.fetch_multi(current, old, **options, &:title)
    p [store.class.name, store.read(current, **options), store.read(old, **options)]
    store.delete(current, **options)
  end
  exit
end

stores.each do |store|
  options = { namespace: SecureRandom.hex }
  store.write(old, old.title, **options)
  raise unless store.read(current, **options).nil?
  hit = store.read_multi(current, old, **options)
  reverse = store.fetch_multi(current, old, **options) { raise "expected cached old version" }
  miss = store.read_multi(old, current, **options)
  fetched = store.fetch_multi(old, current, **options, &:title)
  p [store.class.name, hit.values, reverse.values, miss.values, fetched.values]
  store.write(current, current.title, **options)
  current_hit = store.fetch_multi(old, current, **options) { raise "expected cached current version" }
  old_last = store.fetch_multi(current, old, **options, &:title)
  p [store.class.name, current_hit.values, old_last.values, store.read(current, **options)]
  store.delete(old, **options)
  raise unless hit == { old => "old" } && reverse == hit && miss.empty? && fetched == { current => "new" }
  raise unless current_hit == { current => "new" } && old_last == { old => "old" }
end

Card.cache_versioning = false
raise unless old.eql?(current) && old.cache_key != current.cache_key
stores.each do |store|
  options = { namespace: SecureRandom.hex }
  store.write(current, current.title, **options)
  fetched = store.fetch_multi(current, old, **options, &:title)
  stored = store.read(current, **options)
  p [store.class.name, fetched.values, stored]
  store.write(old, old.title, **options)
  mixed = store.read_multi(current, old, old.cache_key, **options)
  p [store.class.name, mixed[current], mixed[old.cache_key]]
  store.delete(current, **options)
  store.delete(old, **options)
  raise unless fetched == { current => "new" } && stored == "new"
  expected = ARGV.first == "fixed" ? "old" : "new"
  raise unless mixed[current] == expected && mixed[old.cache_key] == "old"
end
