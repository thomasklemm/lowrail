# Changing a column of a temporary SQLite table: in which database is the table afterwards?
require "active_record"; require "sqlite3"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:"); c = ActiveRecord::Base.lease_connection
c.create_table(:imports, temporary: true) { |t| t.string :name }
where = -> { %w[temp main].select { |d| c.select_value("SELECT 1 FROM #{d}.sqlite_master WHERE name = 'imports'") } }
puts "before #{where.()}"; c.change_column_default(:imports, :name, "x"); puts "after #{where.()}"
