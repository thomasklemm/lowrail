# MySQL/MariaDB: what the readers say about temporary tables, and what ordinary code does with that.
require "active_record"; AR = ActiveRecord::Base
AR.establish_connection(adapter: ENV["A"] || "trilogy", socket: "/run/mysqld/mysqld.sock", username: "rails", database: "temps"); c = AR.lease_connection
def t(l) = puts("#{l}: #{begin yield.inspect; rescue => e; "#{e.class} #{e.message.lines.first.strip[0, 120]}"; end}")
c.execute("DROP TABLE IF EXISTS orders"); c.execute("CREATE TABLE orders (id int AUTO_INCREMENT PRIMARY KEY, total int, KEY t (total))")
c.create_table(:orders, temporary: true) { |x| x.string :extra, index: true }; c.create_table(:imports, temporary: true) { |x| x.string :name, index: true }
%w[orders imports].each { |n| t("#{n} columns") { c.columns(n).map(&:name) }; t("#{n} indexes") { c.indexes(n).map(&:name) }; t("#{n} index_exists?") { c.index_exists?(n, n == "orders" ? :extra : :name) } }
t("create") { Class.new(AR) { self.table_name = "orders" }.create!(extra: "x").attributes }
t("remove_index") { c.remove_index(:imports, :name); :done }
