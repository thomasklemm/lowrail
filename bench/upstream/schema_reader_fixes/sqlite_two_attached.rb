# Two attached databases with the same table: which one SQLite, the readers and remove_index use.
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:"); c = ActiveRecord::Base.lease_connection
%w[zeta alpha].each { |d| c.execute "ATTACH '' AS #{d}"; c.execute "CREATE TABLE #{d}.t (#{d} integer)"; c.execute "CREATE INDEX #{d}.same ON t (#{d})" }
p sqlite: c.select_all("SELECT * FROM t").columns, readers: c.columns("t").map(&:name), index: c.indexes("t").map(&:columns)
c.remove_index("T", name: "same"); p zeta: c.select_values("SELECT name FROM zeta.sqlite_master"), alpha: c.select_values("SELECT name FROM alpha.sqlite_master")
p missing: (c.remove_index(:nope, name: "x") rescue [$!.class, $!.message]), if_exists: c.remove_index(:t, name: "x", if_exists: true)
p change_missing: (c.change_column_default(:nope, :x, 1) rescue [$!.class, $!.message])
