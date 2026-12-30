# Expiry in Redis, stores whose server is down, connection pools, delete_matched, namespaces and mixed raw values.
require "active_support/all"
require "active_support/cache"
require "redis-client"
S = ActiveSupport::Cache
def show(name)
  value = begin
    yield
  rescue StandardError, NotImplementedError => e
    "#{e.class}: #{e.message[0, 90]}"
  end
  puts "#{name} => #{value.inspect[0, 200]}"
end
raw = RedisClient.new(host: "127.0.0.1", port: 6399)
ttl = ->(key) { t = raw.call("pttl", key); t.negative? ? t : (t / 5000.0).round * 5 }
redis = ->(**o) { S::RedisCacheStore.new(url: "redis://127.0.0.1:6399/0", **o) }

[{}, { expires_in: 50 }, { race_condition_ttl: 10, expires_in: 50 }, { namespace: "n" }, { pool: false }, { pool: { size: 2, timeout: 1 } }].each do |store_options|
  [nil, { expires_in: 100 }, { expires_in: 0.5.seconds }, { expires_at: Time.now + 100 }, { expires_in: 100, race_condition_ttl: 10 }, { raw: true, expires_in: 100 }, { expires_in: nil }, { unless_exist: true, expires_in: 100 }].each do |o|
    s = redis.(**store_options); s.clear
    k = store_options[:namespace] ? "n:k" : "k"
    label = "redis #{store_options} #{o&.except(:expires_at).inspect}#{" expires_at" if o&.key?(:expires_at)}"
    show("#{label} write") { [s.write("k", "1", o), ttl.(k)] }
    s.clear; show("#{label} write_multi") { [s.write_multi({ "k" => "1", "j" => "2" }, o), ttl.(k)] }
    s.clear; show("#{label} fetch") { [s.fetch("k", o) { "3" }, ttl.(k)] }
    s.clear; show("#{label} fetch_multi") { [s.fetch_multi("k", *[o].compact) { "3" }, ttl.(k)] }
    unless o&.key?(:unless_exist)
      s.clear; show("#{label} increment twice") { [s.increment("k", 1, **o.to_h.slice(:expires_in, :expires_at)), ttl.(k), s.increment("k", 2, **o.to_h.slice(:expires_in, :expires_at)), ttl.(k)] }
      s.clear; show("#{label} write_counter+increment") { [s.write_counter("k", 5, o), s.increment("k"), ttl.(k), s.read_counter("k"), s.read("k"), s.read("k", raw: true)] }
    end
  end
end
s = redis.(); s.clear
%w[a:1 a:2 b:1 A*].each { s.write(_1, 1) }
show("delete_matched") { [s.delete_matched("a:*"), s.exist?("a:1"), s.exist?("b:1"), s.exist?("A*")] }
show("delete_matched regexp") { s.delete_matched(/a/) }
s.write("raw", "text", raw: true); s.write("obj", { a: 1 })
show("raw read as object") { s.read("raw") }
show("object read raw") { s.read("obj", raw: true).class }
show("raw multi") { s.read_multi("raw", "obj", raw: true).transform_values(&:class) }
raw.call("set", "junk", "\x00\x11garbage"); show("garbage") { [s.read("junk"), s.fetch("junk") { :new }, s.read_multi("junk")] }
raw.call("set", "short", "\x04\x08"); show("truncated marshal") { [s.read("short"), s.fetch("short") { :new }, s.read_multi("short")] }
show("namespace proc") { x = redis.(namespace: -> { "p#{1 + 1}" }); x.write("k", 1); raw.call("exists", "p2:k") }
show("counter on object") { s.write("obj2", { a: 1 }); s.increment("obj2") }

down = { "redis down" => S::RedisCacheStore.new(url: "redis://127.0.0.1:1/0", reconnect_attempts: 0), "memcached down" => S::MemCacheStore.new("127.0.0.1:1"),
         "redis handler" => S::RedisCacheStore.new(url: "redis://127.0.0.1:1/0", reconnect_attempts: 0, error_handler: ->(method:, returning:, exception:) { puts "  handler #{method} #{returning.inspect}" }) }
down.each do |name, store|
  store.logger = nil
  [false, true].each do |local|
    body = -> do
      show("#{name} local=#{local} write") { store.write("a", 1) }
      show("#{name} local=#{local} read") { store.read("a") }
      show("#{name} local=#{local} read_multi") { store.read_multi("a", "b") }
      show("#{name} local=#{local} write_multi") { store.write_multi({ "a" => 1 }) }
      show("#{name} local=#{local} read after") { store.read("a") }
      show("#{name} local=#{local} fetch") { store.fetch("a") { 2 } }
      show("#{name} local=#{local} fetch_multi") { store.fetch_multi("a", "b") { 2 } }
      show("#{name} local=#{local} exist") { store.exist?("a") }
      show("#{name} local=#{local} delete") { store.delete("a") }
      show("#{name} local=#{local} delete_multi") { store.delete_multi(["a", "b"]) }
      show("#{name} local=#{local} increment") { store.increment("n") }
      show("#{name} local=#{local} decrement") { store.decrement("n") }
      show("#{name} local=#{local} read_counter") { store.read_counter("n") }
      show("#{name} local=#{local} clear") { store.clear }
      show("#{name} local=#{local} delete_matched") { store.delete_matched("a*") }
    end
    local ? store.with_local_cache(&body) : body.call
  end
end
