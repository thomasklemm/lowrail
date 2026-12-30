# a reader that generates the attribute methods while another thread is between undefining them and finishing `attribute`
require "bundler/inline"; gemfile(true, quiet: true) { source "https://rubygems.org"; %w[activerecord activesupport activemodel].each { gem _1, path: "#{ENV.fetch("RAILS")}/#{_1}" }; gem "sqlite3" }
require "tmpdir"; require "active_support/all"; require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: File.join(Dir.mktmpdir, "race.db"), pool: 5)
ActiveRecord::Base.connection.create_table(:profiles, force: true) { |t| t.json :data; t.string :bio }
def probe = yield rescue $!.class
{ "cold" => ->(k) { }, "after store_accessor on a loaded model" => ->(k) { k.new; k.store_accessor :data, :theme } }.each do |label, prepare|
  k = Class.new(ActiveRecord::Base) { self.table_name = "profiles"; def self.name = "P"; def late = super.to_s.upcase }
  k.schema_cache.clear!; prepare.(k)
  paused, go, done = Queue.new, Queue.new, false
  writer = Thread.new do
    tp = TracePoint.new(:return) { |t| if !done && t.method_id == :undefine_attribute_methods && t.self.equal?(k); done = true; paused << 1; go.pop; end }
    tp.enable(target_thread: Thread.current) { k.attribute :late, :string }
  end
  paused.pop; reader = Thread.new { k.new }; reader.join(3); go << 1; writer.join; reader.join
  x = k.new; x[:late] = "abc"; puts "#{label}: #{[x[:late], probe { x.late }, probe { x.method(:late=).call("def"); x[:late] }].inspect}"
end
