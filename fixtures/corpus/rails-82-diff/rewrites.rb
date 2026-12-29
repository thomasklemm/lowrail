# Run with bundle exec ruby rewrites.rb > rewrites.tsv against disposable cache servers.
require "active_support/all"
require "active_record"
require "action_controller"
require "action_view"
require "action_text"
require "dalli"
require "redis"

Dalli.logger = Logger.new($stderr)

def probe(key)
  result = begin
    yield.inspect
  rescue StandardError => e
    "!#{e.class}: #{e.message.dump}"
  end
  puts "#{key}\t#{result}"
end

class FieldMap < Hash
  def delete(key) = [key, super]
end

[Hash, FieldMap, ActiveSupport::HashWithIndifferentAccess].product([false, true], [[], [:z], [:a, :a, "é", :b], [:b, "a"]]).each_with_index do |(klass, frozen, keys), i|
  probe("hash/extract/#{i}") do
    hash = klass.new.merge!(a: false, b: nil, "é" => "")
    hash.freeze if frozen
    extracted = hash.extract!(*keys)
    [extracted.class, extracted, hash]
  end
end

seconds = [0, 59, 60, 61, -1, 1.5, 3/2r, nil]
fractions = [0, 1, 1/3r, 0.1, -1, 999_999, 1_000_000, nil]
[Time.utc(2024, 2, 29), Time.new(2024, 2, 29, 0, 0, 0, "+00:00")].product(seconds, fractions, [:usec, :nsec]).each_with_index do |(t, s, f, unit), i|
  probe("time/change/#{i}") do
    changed = t.change({ sec: s, unit => f }.freeze)
    [changed.to_r, changed.utc?]
  end
end

["Z", "z", "-00:00", "+00:00", "-00:30", "+23:59", "+24:00", ""].product(["", ".123456789"]).each_with_index do |(zone, fraction), i|
  probe("time/rfc3339/#{i}") do
    t = Time.rfc3339("2020-03-01T12:34:56#{fraction}#{zone}".freeze)
    [t.to_r, t.utc?, t.utc_offset]
  end
end

["ol", "ul"].product(["", "é", "<!-- gap -->", "<span></span>", "<li>中</li>"], ["", "<ol><li>nested</li></ol>", "<pre>a</pre>b"]).each_with_index do |(tag, gap, inside), i|
  probe("text/list/#{i}") do
    ActionText::Fragment.wrap("<#{tag}><li>a#{inside}</li>#{gap}<li>b</li></#{tag}>".freeze).to_plain_text
  end
end

view = ActionView::Base.empty
[:get, :post, :delete, "DELETE", :put, :patch, nil].product([false, "/a?x=1&y=2"], [{}, { multipart: true }, { class: "é" }.freeze]).each_with_index do |(method, url, form), i|
  probe("view/button/#{i}") do
    view.button_to("<go>", url, method: method, form: form, params: { a: [false, "", "é"] })
  end
end

ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
class Item < ActiveRecord::Base
  alias_attribute :rank, :position
  def position = -super
end
Item.connection.create_table(:items) { |t| t.integer :position }
[3, 1, 3, 2, 1, 4].each { |n| Item.create!(position: n) }
[:position, :rank].product([true, false], [[:asc, :asc], [:desc, :desc], [:desc, :asc]], [nil, [2, 4]], [nil, [3, 3]], [1, 3]).each_with_index do |(column, loaded, order, start, finish, size), i|
  probe("batch/#{column}/#{i}") do
    scope = Item.all
    scope.load if loaded
    scope.find_in_batches(cursor: [column, :id], order: order, start: start, finish: finish, batch_size: size).take(8).map { |batch| batch.map(&:id) }
  end
end

Key = Struct.new(:cache_key, :cache_version)
url = "redis://127.0.0.1:6390/8"
stores = { redis: ActiveSupport::Cache::RedisCacheStore.new(url: url),
           legacy: ActiveSupport::Cache::RedisCacheStore.new(redis: Redis.new(url: url)),
           mem: ActiveSupport::Cache::MemCacheStore.new("127.0.0.1:11290") }
pairs = [["city", :city], [:city, "city"], ["é".freeze, :é], ["city", "other"], ["city", "city"],
         [Key.new("city", "v1"), Key.new("city", "v2")], [Key.new("city", "v1"), "city"]]
stores.each do |kind, store|
  probe("#{kind}/direct/0") do
    store.options[:namespace] = "rewrite-#{kind}-direct"
    result = store.with_local_cache do
      store.write("city", 42)
      store.fetch_multi("city", :city) { :miss }
    end
    [result, store.read("city")]
  end

  pairs.product([nil, false, 42], [:cold, :warm, :multi]).each_with_index do |(keys, value, mode), i|
    probe("#{kind}/#{mode}/#{i}") do
      store.options[:namespace] = "rewrite-#{kind}-#{i}"
      store.delete_multi(keys)
      calls = []
      run = lambda do
        mode == :multi ? store.write_multi({ keys.first => value }) : store.write(keys.first, value)
        [store.read_multi(*keys), store.fetch_multi(*keys) { |key| calls << key; :miss }, calls, store.read(keys.first)]
      end
      result = mode == :cold ? run.call : store.with_local_cache(&run)
      [result, store.read(keys.first)]
    end
  end
end
