require "active_record"; gem "pg"; require "stringio"; require "tempfile"; require "active_record/schema_dumper"; AR=ActiveRecord::Base
def t(l) = puts("#{l}: #{begin yield.inspect; rescue => e; "#{e.class} #{e.message.lines.first.strip}"; end}")
def c = AR.lease_connection
cfg = { adapter: "postgresql", host: ENV["PGHOST"], username: "user", database: "dumps" }
["''", '"$user", public', "public", "pg_temp, public", '"Odd.Name", public', "nope"].each { |p|
  AR.remove_connection; AR.establish_connection(cfg)
  c.execute("SET search_path TO #{p}"); c.instance_variable_set(:@schema_search_path, nil)
  t("#{p} cache") { f = Tempfile.new(["c", ".yml"]); AR.connection_pool.schema_cache.dump_to(f.path); YAML.unsafe_load_file(f.path).instance_variable_get(:@data_sources).keys }
  t("  path after") { c.select_value("SHOW search_path") }
  t("  dump") { io = StringIO.new; ActiveRecord::SchemaDumper.dump(AR.connection_pool, io); io.string.scan(/create_table "\S+"/) }
  t("  path after") { c.select_value("SHOW search_path") } }
