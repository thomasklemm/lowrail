# Whether a copy shares nested values with the record it was made from.
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:"); ActiveRecord::Schema.verbose = false
ActiveRecord::Base.connection.create_table(:ps) { |t| t.json :meta }
class P < ActiveRecord::Base; self.table_name = "ps"; end
x = P.new(meta: { "tags" => ["a"] }); x.meta; y = x.dup; y.meta["tags"] << "b"; puts "unsaved: #{x.meta}"
P.create!(meta: { "tags" => ["a"] }); x = P.first; x.meta; y = x.dup; y.meta["tags"] << "b"; puts "loaded: #{x.meta}"
