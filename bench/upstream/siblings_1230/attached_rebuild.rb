# What changing a column of a table in an attached database does to that table.
require "active_record"; require "sqlite3"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:"); c = ActiveRecord::Base.connection
c.execute "ATTACH ':memory:' AS archive"; c.execute "CREATE TABLE archive.old_orders (id integer PRIMARY KEY, name text)"
c.execute "CREATE UNIQUE INDEX archive.order_name ON old_orders (name)"; c.execute "INSERT INTO archive.old_orders (name) VALUES ('saved')"
begin; c.change_column_default("old_orders", "name", "unknown"); puts "change_column_default: done"; rescue => e; puts "change_column_default: #{e.class} #{e.message.lines.first.strip}"; end
%w[archive main].each { |s| puts "#{s}: tables #{c.query_values("SELECT name FROM #{s}.sqlite_master WHERE type = 'table'")}, indexes #{c.query_values("SELECT name FROM #{s}.sqlite_master WHERE type = 'index'")}" }
