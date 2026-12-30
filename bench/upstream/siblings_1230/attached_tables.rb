# Names of attached and ordinary SQLite tables, in the forms an app can write them.
require "active_record"; require "sqlite3"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:"); c = ActiveRecord::Base.connection
def t(l) = puts("#{l}: #{begin yield.inspect; rescue => e; "#{e.class} #{e.message.lines.first.strip[0, 90]}"; end}")
c.execute("CREATE TABLE Orders (id integer PRIMARY KEY, note text)"); c.execute("CREATE VIEW recent AS SELECT * FROM Orders")
c.execute("ATTACH ':memory:' AS other"); c.execute("CREATE TABLE other.Widgets (widget_id integer PRIMARY KEY, name text)"); c.execute("CREATE TABLE other.Orders (oid2 integer PRIMARY KEY)")
c.execute("CREATE TABLE other.generated (a integer, b integer GENERATED ALWAYS AS (a * 2) VIRTUAL, c text COLLATE NOCASE DEFAULT 'x')")
%w[Orders orders recent Widgets widgets other.Widgets other.orders main.orders generated sqlite_master sqlite_schema sqlite_temp_master missing other.missing].each do |n|
  t("columns #{n}") { c.columns(n).map { |x| [x.name, x.type, x.default] } }
  t("pk #{n}") { c.primary_key(n) }
end
t("model") { m = Class.new(ActiveRecord::Base) { self.table_name = "widgets" }; m.create!(name: "a"); [m.count, m.last.attributes] }
t("dump") { s = StringIO.new; ActiveRecord::SchemaDumper.dump(ActiveRecord::Base.connection_pool, s); s.string.scan(/create_table "\w+"/) }
t("tables") { c.tables }
