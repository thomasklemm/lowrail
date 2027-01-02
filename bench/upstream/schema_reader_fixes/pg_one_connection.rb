# One connection: a temporary table made under a transaction-local search path leaves its key in the schema cache. Which rows does update! change?
require "active_record"; AR = ActiveRecord::Base; O = { adapter: "postgresql", host: ENV["PGHOST"], username: "user" }
AR.establish_connection(O.merge(database: "postgres")); c = AR.lease_connection
c.execute("DROP DATABASE IF EXISTS one_connection"); c.execute("CREATE DATABASE one_connection"); AR.establish_connection(O.merge(database: "one_connection")); c = AR.lease_connection
class Report < AR; end
class Book < AR; end
c.execute("CREATE TABLE reports (id serial PRIMARY KEY, n text, code int DEFAULT 99); INSERT INTO reports (n) VALUES ('a'), ('b'), ('c'); CREATE TABLE books (id serial PRIMARY KEY)")
AR.schema_cache.clear!; Book.primary_key
c.transaction do
  c.execute("SET LOCAL search_path TO pg_catalog")
  c.execute("CREATE TEMP TABLE reports (code serial PRIMARY KEY, n text) ON COMMIT DROP")
  c.insert("INSERT INTO reports (n) VALUES ('x')")
end
p key: Report.primary_key
r = begin; Report.find_by!(n: "a").update!(n: "changed"); rescue => e; e.class; end
p update: r, rows: c.select_values("SELECT n FROM reports ORDER BY id")
