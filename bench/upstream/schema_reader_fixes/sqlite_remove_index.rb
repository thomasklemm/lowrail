# remove_index by name through a table that is gone, or another table.
require "active_record"
def fresh = (ActiveRecord::Base.connection_handler.clear_all_connections!; ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:", pool: rand(5..500)); c = ActiveRecord::Base.lease_connection; c.execute("CREATE TABLE a (x integer)"); c.execute("CREATE TABLE b (x integer)"); c.execute("CREATE INDEX i ON a (x)"); c)
%w[a b gone].each { |t| c = fresh; r = (c.remove_index(t, name: "i"); :done) rescue $!.message.lines.first; p t => [r, c.select_values("SELECT name FROM sqlite_master WHERE type = 'index'")] }
