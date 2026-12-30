# Counters while a request's local cache is on and another thread changes the same key.
require "active_support"
require "active_support/cache"
require "active_support/notifications"
require "tmpdir"

def other_thread = Thread.new { yield }.join

stores = {
  memory: -> { ActiveSupport::Cache::MemoryStore.new },
  memory_ns: -> { ActiveSupport::Cache::MemoryStore.new(namespace: "n") },
  file: -> { ActiveSupport::Cache::FileStore.new(Dir.mktmpdir) },
  null: -> { ActiveSupport::Cache::NullStore.new }
}
reads = {
  none: ->(s) {},
  read: ->(s) { s.read("c") },
  read_counter: ->(s) { s.read_counter("c") },
  read_multi: ->(s) { s.read_multi("c") },
  increment: ->(s) { s.increment("c") },
  exist: ->(s) { s.exist?("c") }
}
stores.each do |sname, build|
  reads.each do |rname, read|
    [nil, 10].each do |initial|
      %i[increment decrement].each do |op|
        store = build.call
        store.write("c", initial) if initial
        local = ->(&b) { store.respond_to?(:with_local_cache) ? store.with_local_cache(&b) : b.call }
        result = seen = nil
        local.call do
          read.call(store)
          other_thread { 5.times { store.increment("c") } }
          result = store.public_send(op, "c")
          seen = store.read("c")
        end
        puts "#{sname} after=#{rname} initial=#{initial.inspect} #{op}: returned=#{result.inspect} read_in_request=#{seen.inspect} stored=#{store.read("c").inspect}"
      end
    end
  end
end
