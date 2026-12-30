# Random sequences of ordinary cache calls on every store, with and without the request's local cache.
require "active_support/all"
require "active_support/cache"
require "active_support/core_ext/numeric/time"
require "active_support/core_ext/hash/indifferent_access"
require "active_support/testing/time_helpers"
require "tmpdir"
require "logger"
include ActiveSupport::Testing::TimeHelpers

Versioned = Struct.new(:id, :v) do
  def cache_key = "rec/#{id}"
  def cache_version = v.to_s
end

redis_options = { url: "redis://127.0.0.1:6399/0", pool: false }
STORES = {
  memory: ->(o) { ActiveSupport::Cache::MemoryStore.new(o) },
  file: ->(o) { ActiveSupport::Cache::FileStore.new(Dir.mktmpdir, **o) },
  null: ->(o) { ActiveSupport::Cache::NullStore.new(o) },
  redis: ->(o) { ActiveSupport::Cache::RedisCacheStore.new(**redis_options, **o).tap { |s| s.clear } },
  mem_cache: ->(o) { ActiveSupport::Cache::MemCacheStore.new("127.0.0.1:11399", o.merge(pool: false)).tap { |s| s.clear } }
}
OPTIONS = [{}, { namespace: "ns" }, { expires_in: 100 }, { skip_nil: true }, { race_condition_ttl: 5, expires_in: 100 }, { compress: false, serializer: :marshal_7_1 }, { serializer: :message_pack }]

def key(r)
  [-> { "a" }, -> { "b" }, -> { :c }, -> { ["d", 1] }, -> { Versioned.new(r.rand(2), ENV["PLAIN"] ? 0 : r.rand(2)) }, -> { { x: 1 } }, -> { "é b%" }, -> { "k" * 300 }].sample(random: r).call
end

def value(r) = [1, 0, "s", "é", "x" * 3000, nil, false, [1, { a: 2 }], { "h" => :v }, 1.5, "\xff".b].sample(random: r)

def call_options(r)
  [nil, nil, nil, { expires_in: 10 }, { namespace: "other" }, (ENV["PLAIN"] ? {} : { version: r.rand(2).to_s }), { skip_nil: true }, { force: true }, { unless_exist: true }, { expires_at: Time.at(4_000_000_000) }, { race_condition_ttl: 3 }].sample(random: r)
end

def show(value)
  value.is_a?(Exception) ? "#{value.class}: #{value.message[0, 90].gsub(/0x\h+/, "0x")}" : value.inspect[0, 160]
end

OPS = {
  read: ->(s, r, o) { s.read(key(r), o) },
  write: ->(s, r, o) { !!s.write(key(r), value(r), o) },
  raw_write: ->(s, r, o) { !!s.write("n", r.rand(9).to_s, (o || {}).merge(raw: true)) },
  raw_read: ->(s, r, o) { s.read("n", raw: true) },
  fetch: ->(s, r, o) { v = value(r); s.fetch(key(r), o) { v } },
  fetch_raise: ->(s, r, o) { s.fetch(key(r), o) { raise IOError, "x" } },
  read_multi: ->(s, r, o) { s.read_multi(*Array.new(3) { key(r) }.uniq { _1.inspect }, *[o].compact) },
  write_multi: ->(s, r, o) { !!s.write_multi(Array.new(3) { [key(r), value(r)] }.uniq { _1[0].inspect }.to_h, o) },
  fetch_multi: ->(s, r, o) { v = value(r); s.fetch_multi(*Array.new(3) { key(r) }.uniq { _1.inspect }, *[o].compact) { |k| [k.inspect, v] } },
  delete: ->(s, r, o) { !!s.delete(key(r), o) },
  delete_multi: ->(s, r, o) { s.delete_multi(Array.new(2) { key(r) }.uniq { _1.inspect }, o) },
  exist: ->(s, r, o) { s.exist?(key(r), o) },
  increment: ->(s, r, o) { s.increment("n", r.rand(1..3), **(o || {}).slice(:namespace, :expires_in)) },
  decrement: ->(s, r, o) { s.decrement("n", r.rand(1..3), **(o || {}).slice(:namespace, :expires_in)) },
  write_counter: ->(s, r, o) { !!s.write_counter("n", r.rand(5)) },
  read_counter: ->(s, r, o) { s.read_counter("n") },
  clear: ->(s, r, o) { s.clear; nil },
  cleanup: ->(s, r, o) { s.cleanup; nil },
  other_process: ->(s, r, o) { k, v, w = key(r), value(r), r.rand(2); Thread.new { w.zero? ? s.write(k, v) : s.delete(k) }.join; nil },
  travel: ->(s, r, o) { travel(r.rand(12)); nil }
}
# PLAIN=1: no other process and one version per record.
OPS.delete(:other_process) if ENV["PLAIN"]
WEIGHTS = OPS.keys.flat_map { |k| [k] * (%i[clear cleanup].include?(k) ? 1 : 4) }

seeds = (ENV["SEEDS"] || 60).to_i
STORES.each do |name, build|
  OPTIONS.each_with_index do |store_options, i|
    [false, true].each do |local|
      seeds.times do |seed|
        r = Random.new(seed * 100 + i)
        travel_to(Time.at(1_800_000_000)) unless %i[redis mem_cache].include?(name)
        store = build.call(store_options.dup)
        run = -> do
          25.times do |step|
            op = WEIGHTS.sample(random: r)
            next if op == :travel && %i[redis mem_cache].include?(name)
            op_options = call_options(r)
            result = begin
              show(OPS[op].call(store, r, op_options))
            rescue StandardError, NotImplementedError => e
              show(e)
            end
            puts "#{name} opts=#{store_options} local=#{local} seed=#{seed} step=#{step} #{op}(#{op_options.inspect}) => #{result}"
          end
        end
        local && store.respond_to?(:with_local_cache) ? store.with_local_cache(&run) : run.call
        travel_back
      end
    end
  end
end
