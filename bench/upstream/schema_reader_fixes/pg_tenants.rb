# Connections share a schema cache but use different search paths: which key do they get, and which rows does update! change?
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
# As tenants.rb: can a model on the permanent table change the wrong rows after a connection on another path cached the temporary key?
def t1 = Thread.new { Thread.current.report_on_exception = false; AR.connection_pool.with_connection { |x| x.execute("SET search_path TO t1"); begin yield x ensure x.execute("SET search_path TO public") end } }.value
c.execute("CREATE SCHEMA t1; CREATE SCHEMA t2; CREATE TABLE t1.reports (id serial PRIMARY KEY, n text, code int DEFAULT 99); INSERT INTO t1.reports (n) VALUES ('a'), ('b'), ('c')")
{ "raw insert fills the cache" => ->(m) { c.insert("INSERT INTO reports (n) VALUES ('x')") }, "model in t2 fills the cache" => ->(m) { m.primary_key } }.each do |l, fill|
  puts "-- #{l}"; c.execute("UPDATE t1.reports SET n = chr(96 + id)"); AR.schema_cache.clear!
  path!("t1"); AR.schema_cache.data_source_exists?("reports"); path!("t2")
  c.execute("DROP TABLE IF EXISTS pg_temp.reports; CREATE TEMPORARY TABLE reports (code serial PRIMARY KEY, n text)")
  m = Class.new(AR) { self.table_name = "reports"; def self.name = "Report" }
  t("fill") { fill.(m) }
  t("t1: key") { t1 { m.primary_key } }
  t("t1: update! of the record 'a'") { t1 { m.find_by(n: "a").update!(n: "changed") } }
  t("t1: permanent rows") { c.select_values("SELECT n FROM t1.reports ORDER BY id") }
end
puts "-- control: same steps, no temporary table"
c.execute("DROP TABLE pg_temp.reports; UPDATE t1.reports SET n = chr(96 + id)"); AR.schema_cache.clear!
path!("t1"); AR.schema_cache.data_source_exists?("reports"); path!("t2")
m = Class.new(AR) { self.table_name = "reports"; def self.name = "Report" }
t("fill") { AR.schema_cache.primary_keys("reports") }
t("t1: key") { t1 { m.primary_key } }
t("t1: update! of the record 'a'") { t1 { m.find_by(n: "a").update!(n: "changed") } }
t("t1: permanent rows") { c.select_values("SELECT n FROM t1.reports ORDER BY id") }
puts "-- temporary table named like a catalog relation"
path!("public"); c.execute("CREATE TEMPORARY TABLE pg_language (mine int PRIMARY KEY)"); t("primary_key pg_language") { c.primary_key("pg_language") }
