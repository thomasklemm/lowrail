# As pg_shared_cache.rb, but the permanent table also has a column with the name of the temporary table's key. Prints the IDs inserts return.
# Shared: a fresh database per checkout (name from RS2_DB or the script), dropped at exit. Set RS2_HOST, RS2_PORT, RS2_USER to use another server.
require "active_record"; gem "pg"; require "stringio"; require "tempfile"; require "active_record/schema_dumper"
AR = ActiveRecord::Base
OPTS = { adapter: ENV["ADAPTER"] || "postgresql", host: ENV["RS2_HOST"] || ENV["PGHOST"], port: ENV["RS2_PORT"], username: ENV["RS2_USER"] || "user" }.compact
DB = "rs2_#{File.basename($0, ".rb").tr("-", "_")}_#{$$}"
AR.establish_connection(OPTS.merge(database: ENV["ADMIN_DB"] || "postgres")); AR.connection_pool.with_connection { |c| c.execute("CREATE DATABASE #{DB}") }
CFG = OPTS.merge(database: DB, prepared_statements: ENV["PS"] != "false", pool: 5)
AR.establish_connection(CFG)
$0 = "rs2"; MAIN = $$
at_exit { if $$ == MAIN then AR.remove_connection rescue 0; AR.establish_connection(OPTS.merge(database: ENV["ADMIN_DB"] || "postgres")); AR.connection_pool.with_connection { |c| c.execute("DROP DATABASE #{DB} #{"CASCADE" if ENV["ADMIN_DB"]}#{"WITH (FORCE)" if !ENV["ADMIN_DB"] && c.try(:database_version).to_i >= 13_00_00}") } end }
def t(l) = puts("#{l}: #{begin yield.inspect; rescue Exception => e; "#{e.class} #{e.message.lines.first.strip.gsub(/0x\h+/, "")[0, 150]}"; end}")
def c = AR.lease_connection
def path!(p) = (c.execute("SET search_path TO #{p}"); c.instance_variable_set(:@schema_search_path, nil))
def names(x) = x.is_a?(Array) ? x.map(&:name) : x
# One thread has a temporary table that hides a permanent one and is the first to load its columns. Other threads share the schema cache.
c.execute("CREATE TABLE orders (id bigserial PRIMARY KEY, total int, note text, code int DEFAULT 99); CREATE INDEX orders_note ON orders (note)")
AR.connection_pool.release_connection
def model = Class.new(AR) { self.table_name = "orders"; def self.name = "Order" }
def other = Thread.new { Thread.current.report_on_exception = false; AR.connection_pool.with_connection { yield } }.value
def scenario(label)
  AR.schema_cache.clear!; puts "-- #{label}"
  c.execute("CREATE TEMPORARY TABLE orders (code serial PRIMARY KEY, extra text)")
  yield
ensure
  c.execute("DROP TABLE IF EXISTS pg_temp.orders")
end
read = ->(m) { [m.primary_key, m.column_names] }
scenario("temporary table seen first") do
  t("its own connection: model") { read.(model) }
  t("its own connection: create!") { model.create!(extra: "x").attributes }
  m = model
  t("other connection: model") { other { read.(m) } }
  t("other connection: create!(note:)") { other { m.create!(note: "n").attributes } }
  t("other connection: insert") { other { AR.lease_connection.insert("INSERT INTO orders (note) VALUES ('n')") } }
  t("other connection: cached indexes") { other { AR.schema_cache.indexes("orders").map(&:name) } }
end
m = model
t("after DROP, other connection: create!(note:)") { other { m.create!(note: "n").attributes } }
c.execute("TRUNCATE orders RESTART IDENTITY")
scenario("permanent table seen first") do
  m = model; other { read.(m) }
  t("its own connection: model") { read.(m) }
  t("its own connection: create!(extra:)") { m.create!(extra: "x").attributes }
  t("its own connection: connection.insert") { c.insert("INSERT INTO orders (extra) VALUES ('x')") }
  t("connection.columns / primary_key") { [names(c.columns("orders")), c.primary_key("orders")] }
end
c.execute("TRUNCATE orders RESTART IDENTITY")
scenario("only raw SQL: the connection with the temporary table inserts first") do
  t("its own connection: connection.insert") { c.insert("INSERT INTO orders (extra) VALUES ('x')") }
  t("other connection: connection.insert") { other { AR.lease_connection.insert("INSERT INTO orders (note) VALUES ('n')") } }
end
t("after DROP, other connection: connection.insert") { other { AR.lease_connection.insert("INSERT INTO orders (note) VALUES ('n')") } }
t("after DROP, other connection: Model.find") { m = model; other { m.find(1).note } }
