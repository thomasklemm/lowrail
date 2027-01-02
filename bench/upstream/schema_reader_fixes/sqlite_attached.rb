# Every schema reader, the dumper, the schema cache and every altering method for attached, temporary, hidden and system
# SQLite tables. One line per call. Each altering method runs on a database of its own.
require "active_record"; require "sqlite3"; require "stringio"; require "tempfile"; require "active_record/schema_dumper"
AR = ActiveRecord::Base
SETUP = <<~SQL.split(";\n").map(&:strip).reject(&:empty?)
  CREATE TABLE people (id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL, "name" varchar COLLATE "NOCASE" DEFAULT 'x', "n" integer, CONSTRAINT people_check CHECK (n > 0));
  CREATE INDEX index_people_on_name ON people ("name" DESC) WHERE n > 1;
  CREATE INDEX shared_name ON people ("n");
  CREATE TABLE "both" ("id" integer PRIMARY KEY, "in_main" text);
  CREATE INDEX both_main ON "both" ("in_main");
  CREATE VIEW people_view AS SELECT id, name FROM people;
  ATTACH ':memory:' AS archive;
  ATTACH ':memory:' AS "second one";
  CREATE TABLE archive.owners ("id" integer PRIMARY KEY);
  CREATE TABLE archive.Old_Orders ("code" INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL, "name" varchar(20) COLLATE "NOCASE" DEFAULT 'a', "owner_id" integer, "n" integer NOT NULL DEFAULT 1, "twice" integer GENERATED ALWAYS AS (n * 2) STORED, CONSTRAINT order_check CHECK (n > 0), CONSTRAINT "fk_owner" FOREIGN KEY ("owner_id") REFERENCES "owners" ("id") ON DELETE CASCADE DEFERRABLE INITIALLY DEFERRED);
  CREATE UNIQUE INDEX archive.order_name ON Old_Orders ("name" DESC) WHERE n > 1;
  CREATE INDEX archive.order_plain ON Old_Orders ("owner_id", "n");
  CREATE INDEX archive.order_expr ON Old_Orders (lower(name));
  CREATE INDEX archive.shared_name ON Old_Orders ("owner_id");
  CREATE INDEX archive.index_Old_Orders_on_name ON Old_Orders ("name");
  CREATE TABLE archive.plain ("id" integer PRIMARY KEY, "a" text, "b" integer);
  CREATE INDEX archive.plain_a ON plain ("a");
  CREATE TABLE archive.cpk ("a" integer, "b" integer, PRIMARY KEY ("b", "a"));
  CREATE TABLE archive."both" ("aid" integer PRIMARY KEY, "in_archive" text);
  CREATE TABLE archive.twice_attached ("first_attached" text);
  CREATE TABLE "second one".twice_attached ("second_attached" text);
  CREATE TABLE "second one".only_second ("z" text PRIMARY KEY);
  CREATE VIEW archive.old_view AS SELECT code, name FROM Old_Orders;
  CREATE VIRTUAL TABLE archive.old_fts USING fts5(title, body);
  CREATE TABLE hidden ("id" integer PRIMARY KEY, "perm" text COLLATE "NOCASE", CONSTRAINT perm_check CHECK (id > 0));
  CREATE INDEX hidden_perm ON hidden ("perm");
  CREATE TEMP TABLE hidden ("tid" integer PRIMARY KEY, "tmp" text);
  CREATE INDEX temp.hidden_tmp ON hidden ("tmp");
  CREATE TEMP TABLE only_temp ("id" integer PRIMARY KEY, "q" text, "r" text);
  CREATE INDEX temp.shared_name ON only_temp ("q", "r" DESC);
  INSERT INTO archive.owners VALUES (1);
  INSERT INTO archive.Old_Orders (name, owner_id, n) VALUES ('saved', 1, 2);
  INSERT INTO archive.plain (a, b) VALUES ('p', 1)
SQL
def fresh
  AR.remove_connection rescue nil
  AR.establish_connection(adapter: "sqlite3", database: ":memory:"); c = AR.lease_connection
  SETUP.each { |s| c.execute(s) }; c
end
def show(v)
  case v
  when Hash then v.map { |k, x| "#{k.inspect}=>#{show(x)}" }.join(" ")
  when Array then "[#{v.map { |x| show(x) }.join(", ")}]"
  when ActiveRecord::ConnectionAdapters::Column then [v.name, v.sql_type, v.type, v.default, v.null, v.default_function, v.collation, v.auto_increment?, v.virtual?, v.send(:instance_variable_get, :@rowid)].inspect
  when ActiveRecord::ConnectionAdapters::IndexDefinition then [v.table, v.name, v.unique, v.columns, v.orders, v.where].inspect
  when Struct then v.to_a.inspect
  else v.inspect.gsub(/0x\h+/, "") end
end
def t(l) = puts("#{l}: #{begin show(yield); rescue => e; "#{e.class} #{e.message.lines.first.strip[0, 120]}"; end}")
NAMES = ["people", "PEOPLE", "both", "people_view", "Old_Orders", "old_orders", "plain", "cpk", "twice_attached", "only_second", "old_view", "OLD_VIEW", "old_fts", "hidden", "Hidden", "only_temp", "sqlite_master", "SQLITE_MASTER", "sqlite_schema", "sqlite_temp_master", "sqlite_sequence", "pragma_table_info", "json_each", "archive.plain", "main.people", "missing", "", "qu'ote", "index_people_on_name"]
c = fresh
READERS = %i[columns primary_key primary_keys indexes foreign_keys check_constraints table_options table_exists? view_exists? data_source_exists? virtual_table_exists?]
NAMES.each { |n| READERS.each { |m| t("#{m} #{n}") { c.public_send(m, n) } } }
lists = NAMES - ["missing", "", "qu'ote", "archive.plain", "main.people", "index_people_on_name"]
if ActiveRecord::VERSION::STRING > "8.2"
  %i[columns primary_keys indexes foreign_keys check_constraints].each { |m| t("list = single #{m}") { c.public_send(m, lists) == lists.index_with { |n| c.public_send(m, n) } }; t("list with missing #{m}") { c.public_send(m, ["plain", "missing"]).keys }; t("empty #{m}") { c.public_send(m, []) } }
end
%i[tables views data_sources virtual_tables].each { |m| t(m) { c.public_send(m) } }
%w[plain Old_Orders old_orders only_second hidden only_temp both sqlite_master old_view].each do |n|
  t("model #{n}") { k = Class.new(AR) { self.table_name = n; self.inheritance_column = nil }; [k.primary_key, k.column_names, k.all.map(&:attributes)] }
  t("model create #{n}") { k = Class.new(AR) { self.table_name = n; self.inheritance_column = nil }; r = k.create!; [r.id, r.reload.attributes] }
  t("schema_cache #{n}") { s = AR.schema_cache; [s.columns(n).map(&:name), s.primary_keys(n), s.indexes(n).map(&:name)] }
end
c = fresh
io = StringIO.new; begin ActiveRecord::SchemaDumper.dump(AR.connection_pool, io); rescue => e; io.puts "dump raised #{e.class} #{e.message}"; end
puts io.string.sub(/\A.*?do\n/m, "")
t("cache dump") { f = Tempfile.new(["c", ".yml"]); AR.connection_pool.schema_cache.dump_to(f.path); y = YAML.unsafe_load_file(f.path); y.instance_variables.grep_v(/version/).to_h { |i| [i, y.instance_variable_get(i)] }.slice(:@columns, :@primary_keys, :@data_sources, :@indexes).transform_values { |h| h.sort.to_h } }
STATE = -> { %w[main temp archive].to_h { |d| [d, c.query_rows("SELECT type, name, sql FROM #{d}.sqlite_master WHERE name NOT LIKE 'sqlite%' AND name NOT LIKE 'old_fts%' ORDER BY name").map { |r| r.join(" ") }] } } rescue 0
STATE2 = ->(c) { %w[main temp archive].to_h { |d| [d, c.select_rows("SELECT type, name, sql FROM #{d}.sqlite_master WHERE name NOT LIKE 'sqlite%' AND name NOT LIKE 'old_fts%' ORDER BY name").map { |r| r.join(" ") }] } }
ALTERS = {
  add_column: ->(c, n, k) { c.add_column(n, :extra, :string) }, add_column_rebuild: ->(c, n, k) { c.add_column(n, :extra, :string, null: false) },
  remove_column: ->(c, n, k) { c.remove_column(n, k) }, remove_columns: ->(c, n, k) { c.remove_columns(n, k) },
  change_column: ->(c, n, k) { c.change_column(n, k, :text, limit: 9) }, change_column_default: ->(c, n, k) { c.change_column_default(n, k, "9") },
  change_column_null: ->(c, n, k) { c.change_column_null(n, k, false, "7") }, rename_column: ->(c, n, k) { c.rename_column(n, k, :renamed) },
  add_timestamps: ->(c, n, k) { c.add_timestamps(n, default: "2020-01-01") }, add_reference: ->(c, n, k) { c.add_reference(n, :person, foreign_key: true) },
  add_foreign_key: ->(c, n, k) { c.add_foreign_key(n, :people, column: k) }, remove_foreign_key: ->(c, n, k) { c.remove_foreign_key(n, :owners) },
  add_check: ->(c, n, k) { c.add_check_constraint(n, "1 > 0", name: "one") }, remove_check: ->(c, n, k) { c.remove_check_constraint(n, name: "order_check") },
  add_index: ->(c, n, k) { c.add_index(n, k, name: "new_idx") }, remove_index: ->(c, n, k) { c.remove_index(n, name: c.indexes(n).first&.name || "none") }, remove_index_column: ->(c, n, k) { c.remove_index(n, k) },
  rename_index: ->(c, n, k) { c.rename_index(n, c.indexes(n).first&.name || "none", "renamed_idx") },
  index_exists: ->(c, n, k) { c.index_exists?(n, k) }, column_exists: ->(c, n, k) { c.column_exists?(n, k) }, fk_exists: ->(c, n, k) { c.foreign_key_exists?(n, :owners) }, index_name_exists: ->(c, n, k) { c.index_name_exists?(n, "plain_a") },
  rename_table: ->(c, n, k) { c.rename_table(n, "renamed_table") }, drop_table: ->(c, n, k) { c.drop_table(n) }, truncate: ->(c, n, k) { c.truncate(n) }, change_table: ->(c, n, k) { c.change_table(n) { |x| x.string :more; x.remove k } },
  create_if_not_exists: ->(c, n, k) { c.create_table(n, if_not_exists: true) { |x| x.string :y } }, create_force: ->(c, n, k) { c.create_table(n, force: true) { |x| x.string :y } },
  insert_all: ->(c, n, k) { Class.new(AR) { self.table_name = n }.insert_all([{ k => "3" }]).to_a }, upsert: ->(c, n, k) { Class.new(AR) { self.table_name = n }.upsert_all([{ k => "3" }], unique_by: k).to_a },
  fixtures: ->(c, n, k) { c.insert_fixtures_set({ n => [{ k => "5" }] }, [n]) },
}
{ "people" => "name", "plain" => "a", "Old_Orders" => "name", "old_orders" => "name", "hidden" => "tmp", "only_temp" => "q", "both" => "in_main", "old_view" => "name", "missing" => "a" }.each do |n, k|
  ALTERS.each do |m, body|
    c = fresh; before = STATE2.(c)
    t("alter #{m} #{n}") { r = body.(c, n, k); r.is_a?(SQLite3::Statement) || r.is_a?(Array) && m !~ /insert|upsert/ ? :done : (r == true || r == false || r.is_a?(Array) ? r : :done) }
    after = STATE2.(c)
    before.each { |d, rows| (rows - after[d]).each { |r| puts "   #{d} - #{r}" }; (after[d] - rows).each { |r| puts "   #{d} + #{r}" } }
    t("   rows") { [c.select_rows("SELECT * FROM #{n}").size] } unless m == :drop_table || m == :rename_table
  end
end
