# Whether dup of an unsaved record changes a YAML default nobody edited, by where the default repeats an array, and what it inserts.
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:"); ActiveRecord::Schema.verbose = false
list = ["x"]
{ "no repeat" => { "a" => ["x"], "b" => ["x"] }, "two values" => { "a" => list, "b" => list }, "hash key and value" => { list => 1, "a" => list } }.each_with_index do |(name, default), i|
  ActiveRecord::Base.lease_connection.create_table("items#{i}") { |t| t.text :prefs, default: YAML.dump(default) }
  klass = Class.new(ActiveRecord::Base) { self.table_name = "items#{i}"; def self.name = "Item"; self.partial_inserts = true; serialize :prefs, coder: YAML }
  [false, true].each do |freeze|
    item = klass.new; item.prefs; item.prefs["a"].freeze if freeze
    copy = item.dup; changed = copy.changed; sql = []
    ActiveSupport::Notifications.subscribed(->(*, e) { sql << e[:sql] if e[:sql].start_with?("INSERT") }, "sql.active_record") { copy.save! }
    puts "#{name}#{", frozen after reading" if freeze}: changed #{changed}, #{sql.first[/DEFAULT VALUES|\(.*?\)/]}, reloaded equal #{klass.find(copy.id).prefs == item.prefs}"
  end
end
