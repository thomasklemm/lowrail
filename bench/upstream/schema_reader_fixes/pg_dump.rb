# Schema dump and cache dump with and without a temporary table that hides a permanent one. The pairs must be equal.
require "active_record"; gem "pg"; require "stringio"; require "tempfile"; require "active_record/schema_dumper"
AR = ActiveRecord::Base; o = { adapter: "postgresql", host: ENV["PGHOST"], username: "user" }
AR.establish_connection(o.merge(database: "postgres")); c = AR.lease_connection
c.execute("DROP DATABASE IF EXISTS dumps"); c.execute("CREATE DATABASE dumps"); AR.remove_connection; AR.establish_connection(o.merge(database: "dumps")); c = AR.lease_connection
c.execute("CREATE SCHEMA other"); c.execute("CREATE EXTENSION btree_gist")
c.execute("CREATE TYPE mood AS ENUM ('a')")
%w[public other].each { |s|
  c.execute("CREATE TABLE #{s}.owners (id bigserial PRIMARY KEY)")
  c.execute("CREATE TABLE #{s}.orders (id bigserial PRIMARY KEY, total int CHECK (total > 0), m mood, code varchar(3) UNIQUE, owner_id bigint REFERENCES #{s}.owners ON DELETE CASCADE, r int4range, CONSTRAINT ex EXCLUDE USING gist (r WITH &&))")
  c.execute("CREATE INDEX #{s}_total ON #{s}.orders (total) WHERE total > 1"); c.execute("COMMENT ON TABLE #{s}.orders IS 'permanent #{s}'")
  c.execute("CREATE TABLE #{s}.lines (id bigserial PRIMARY KEY, order_id bigint REFERENCES #{s}.orders)") }
c.execute("CREATE MATERIALIZED VIEW mv AS SELECT id FROM orders"); c.execute("CREATE INDEX mvi ON mv (id)")
dump = ->(schemas) { ActiveRecord.dump_schemas = schemas; io = StringIO.new; begin ActiveRecord::SchemaDumper.dump(AR.connection_pool, io); rescue => e; io.puts "#{e.class} #{e.message}"; end; io.string }
cache = -> { f = Tempfile.new(["c", ".yml"]); AR.connection_pool.schema_cache.dump_to(f.path); File.read(f.path) }
ALL = [:schema_search_path, :all, "public", "other", "public,other"]
before = ALL.to_h { |s| [s, dump.(s)] }; cb = cache.(); path = c.schema_search_path
%w[orders lines mv].each { |t| c.execute("CREATE TEMP TABLE #{t} (tid serial PRIMARY KEY, extra text UNIQUE, CHECK (tid > 0))"); c.execute("CREATE INDEX tmp_#{t} ON pg_temp.#{t} (extra, tid)") }
c.execute("CREATE TEMP TABLE only_temp (id serial PRIMARY KEY)")
ALL.each { |s| a = dump.(s); puts "dump #{s}: #{a == before[s] ? "same" : "DIFFERENT"}"; if a != before[s] then File.write("/tmp/x1", before[s]); File.write("/tmp/x2", a); puts `diff /tmp/x1 /tmp/x2` end }
ca = cache.(); puts "cache: #{ca == cb ? "same" : "DIFFERENT"}"; if ca != cb then File.write("/tmp/x1", cb); File.write("/tmp/x2", ca); puts `diff /tmp/x1 /tmp/x2 | head -12` end
puts "path restored: #{c.schema_search_path == path} #{c.select_value("SHOW search_path")}; after: #{c.columns("orders").map(&:name)}"
c.execute("SET search_path TO other, public"); AR.remove_connection
