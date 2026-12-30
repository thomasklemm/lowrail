begin; require "redis"; rescue LoadError; end
require "active_support/all"
require "active_support/cache"
S = ActiveSupport::Cache
stores = {}
stores["redis"] = (S::RedisCacheStore.new(url: "redis://127.0.0.1:6399/0") rescue "#{$!.class}: #{$!.message[0,80]}")
stores["memcached"] = (S::MemCacheStore.new("127.0.0.1:11299") rescue "#{$!.class}: #{$!.message[0,80]}")
class Card; def initialize(id) = @id = id; def cache_key = "cards/#{@id}"; end
stores.each do |n, s|
  (puts "#{n}: #{s}"; next) if s.is_a?(String)
  s.clear
  r = {}
  s.write("a", "7", raw: true)
  s.with_local_cache { s.read("a", raw: true) << "x"; r["single read then edit"] = s.read("a", raw: true) }
  s.with_local_cache { s.read_multi("a", raw: true)["a"] << "x"; r["read_multi then edit"] = s.read("a", raw: true) }
  s.with_local_cache { s.read_multi("a", raw: true)["a"].force_encoding("BINARY"); r["read_multi then force_encoding"] = s.read("a", raw: true).encoding }
  s.write("n/1", 1)
  s.with_local_cache { b = 0; s.fetch_multi("n/1", :"n/1") { b += 1; :miss }; r["string+symbol: block runs"] = b; r["value after"] = s.read("n/1") }
  s.write(Card.new(1), "html")
  s.with_local_cache { b = 0; s.fetch_multi(Card.new(1), Card.new(1)) { b += 1; "html" }; r["two objects, one key: block runs"] = b }
  b = 0; s.fetch_multi(Card.new(1), Card.new(1)) { b += 1; "html" }; r["same, no local cache"] = b
  puts "#{n}: #{r.inspect}"
end
