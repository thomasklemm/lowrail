# Astra's findings on the SQLite fix, each on a fresh database.
require "active_record"
ActiveRecord::Migration.verbose = false
def fresh
  ActiveRecord::Base.connection_handler.clear_all_connections!
  GC.start
  ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
  c = ActiveRecord::Base.lease_connection
  c.execute "ATTACH '' AS archive"
  c
end
def try = yield.inspect rescue "#{$!.class}: #{$!.message[0, 110]}"
def objects(c) = %w[main temp archive].to_h { |d| [d, c.select_rows("SELECT type, name, sql FROM #{d}.sqlite_master ORDER BY name")] }
def show(label, c, result) = (puts "#{label}: #{result}"; objects(c).each { |d, r| puts "    #{d}: #{r.inspect}" unless r.empty? })

c = fresh
c.execute "CREATE TABLE archive.old_orders(id integer primary key, name text, CONSTRAINT ck CHECK (id>0))"
c.execute "CREATE TABLE archive.pragma_database_list(seq integer, name text)"
c.execute "INSERT INTO archive.pragma_database_list VALUES (0,'main')"
show "1 rebuild, table named pragma_database_list", c, try { c.change_column_default(:old_orders, :name, "x"); :done }

c = fresh
c.execute "CREATE TABLE people(id integer primary key, code text)"
c.execute "CREATE UNIQUE INDEX index_old_orders_on_name ON people(code)"
c.execute "CREATE TABLE archive.old_orders(id integer primary key, name text)"
c.execute "CREATE INDEX archive.index_old_orders_on_name ON old_orders(name)"
show "2a remove_index attached", c, try { c.remove_index(:old_orders, :name); :done }

c = fresh
c.execute "CREATE TABLE people(id integer primary key, name text)"
c.execute "CREATE INDEX same ON people(name)"
c.execute "CREATE TEMP TABLE users(id integer primary key, code text)"
c.execute "CREATE INDEX temp.same ON users(code)"
show "2b remove_index main, same name in temp", c, try { c.remove_index(:people, :name); :done }

%w[rename_table rename_column].each do |m|
  c = fresh
  c.execute "CREATE TABLE archive.old_orders(id integer primary key, name text)"
  c.execute "CREATE INDEX archive.index_old_orders_on_name ON old_orders(name)"
  args = m == "rename_table" ? [:old_orders, :new_orders] : [:old_orders, :name, :title]
  show "3 #{m}", c, try { c.send(m, *args); :done }
end

c = fresh
c.execute "CREATE TABLE empty_table(i integer)"
c.execute "CREATE TABLE pragma_index_info(i integer)"
puts "4 indexes, table named pragma_index_info: #{try { c.indexes("empty_table") }}"
