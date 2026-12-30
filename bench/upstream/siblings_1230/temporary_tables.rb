# PostgreSQL temporary tables: one of its own, and one that hides a permanent table. One line per call.
require "active_record"; gem "pg"
opts = { adapter: "postgresql", host: ENV["PGHOST"], username: "postgres" }
ActiveRecord::Base.establish_connection(opts.merge(database: "postgres")); c = ActiveRecord::Base.connection
c.execute("DROP DATABASE IF EXISTS temps"); c.execute("CREATE DATABASE temps"); ActiveRecord::Base.establish_connection(opts.merge(database: "temps")); c = ActiveRecord::Base.connection
def t(l) = puts("#{l}: #{begin yield.inspect; rescue => e; "#{e.class} #{e.message.lines.first.strip.gsub(/0x\h+/, "")[0, 120]}"; end}")
info = ->(n) { %i[columns primary_key primary_keys indexes check_constraints foreign_keys unique_constraints exclusion_constraints table_comment table_options table_exists? data_source_exists?].each { |m| t("  #{m} #{n}") { r = c.public_send(m, n); r.is_a?(Array) ? r.map { |x| x.respond_to?(:name) ? x.name : x }.sort : r } } }
model = ->(n, pk = nil) { Class.new(ActiveRecord::Base) { self.table_name = n; self.primary_key = pk if pk } }
c.execute("CREATE TABLE orders (id bigserial PRIMARY KEY, total int CHECK (total > 0), note text)"); c.execute("CREATE INDEX orders_note ON orders (note)"); c.execute("COMMENT ON TABLE orders IS 'permanent'")
puts "before any temporary table"; info.("orders"); info.("pg_class")
c.create_table(:imports, temporary: true) { |x| x.string :name, index: true }
c.create_table(:codes, primary_key: :code, id: :serial, temporary: true) { |x| x.string :name }
puts "temporary only"; info.("imports"); info.("codes")
t("connection.insert") { c.insert("INSERT INTO imports (name) VALUES ('a')") }
t("connection.insert code") { c.insert("INSERT INTO codes (name) VALUES ('a')") }
t("exec_insert") { c.exec_insert("INSERT INTO codes (name) VALUES ('b')").rows }
t("model create") { model.("imports").create!(name: "m").id }
t("model codes") { m = model.("codes"); [m.primary_key, m.create!(name: "c").attributes, m.find_by(name: "c").update!(name: "d")] }
t("model codes explicit") { m = model.("codes", "code"); [m.create!(name: "c").id, m.last.name] }
t("insert_all") { model.("codes", "code").insert_all([{ name: "z" }]).rows }
t("reset_pk_sequence!") { c.reset_pk_sequence!("codes") }
t("fixtures insert") { c.insert_fixtures_set({ "codes" => [{ "code" => 90, "name" => "f" }] }); c.query_value("SELECT count(*) FROM codes") }
t("add_column, change") { c.add_column(:codes, :x, :integer); c.columns("codes").map(&:name) }
t("add_index") { c.add_index(:codes, :name); c.index_exists?(:codes, :name) }
t("remove_index") { c.remove_index(:codes, :name); c.indexes("codes").size }
t("rename_table") { c.rename_table(:codes, :codes2); c.primary_key("codes2") }
c.create_table(:orders, temporary: true) { |x| x.integer :total; x.string :extra, index: true }
puts "temporary hides permanent"; info.("orders"); info.("public.orders")
t("model create") { model.("orders").create!(total: 1, extra: "x").attributes }
t("model where") { model.("orders").where(extra: "x").count }
t("model public") { model.("public.orders").create!(total: 1, note: "x").attributes }
t("schema cache") { s = ActiveRecord::Base.schema_cache; s.clear!; [s.columns("orders").map(&:name), s.primary_keys("orders"), s.indexes("orders").map(&:name)] }
c.schema_search_path = "pg_temp, public"; puts "pg_temp on the path"; info.("orders")
c.schema_search_path = "public, pg_temp"; puts "pg_temp last"; info.("orders")
c.schema_search_path = "public"; c.execute("DROP TABLE pg_temp.orders"); puts "dropped"; info.("orders")
t("tables") { c.tables }
