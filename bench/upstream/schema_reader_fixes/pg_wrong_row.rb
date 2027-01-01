# A temporary table hides a permanent one while the model's schema is loaded, then the permanent row is updated.
require "active_record"; AR = ActiveRecord::Base; O = { adapter: "postgresql", host: ENV["PGHOST"], username: "user" }
AR.establish_connection(O.merge(database: "postgres")); c = AR.lease_connection
c.execute("DROP DATABASE IF EXISTS wrong_row"); c.execute("CREATE DATABASE wrong_row"); AR.establish_connection(O.merge(database: "wrong_row")); c = AR.lease_connection
class Order < AR; end
c.execute("CREATE TABLE orders (id text PRIMARY KEY, note text); INSERT INTO orders VALUES ('01', 'first'), ('1', 'second'); CREATE TEMP TABLE orders (code serial PRIMARY KEY, id int, note text)")
p [Order.columns_hash["id"].type, Order.primary_key]
c.execute("DROP TABLE pg_temp.orders")
r = begin; o = Order.find_by!(note: "first"); [o.id, o.update!(note: "changed")]; rescue => e; e.message.lines.first; end; p r
p c.select_rows("SELECT * FROM orders ORDER BY id")
