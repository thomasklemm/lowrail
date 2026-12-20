# frozen_string_literal: true

require "active_record"

ActiveRecord::Base.establish_connection(
  adapter: "postgresql",
  database: "activerecord_unittest",
  username: ENV.fetch("PGUSER", "antigravity"),
  host: ENV.fetch("PGHOST", "/var/run/postgresql"),
  prepared_statements: false
)

conn = ActiveRecord::Base.lease_connection
conn.execute(<<~SQL)
  CREATE TABLE IF NOT EXISTS pgq1_items (
    id serial PRIMARY KEY,
    title varchar(255) NOT NULL,
    body text NOT NULL,
    tag varchar(64) NOT NULL
  )
SQL

class Pgq1Item < ActiveRecord::Base
  self.table_name = "pgq1_items"
end

STR_PLAIN = "Hello, PostgreSQL world!"
STR_ESCAPED = "O'Reilly's guide to PostgreSQL 'quoting'"
ROWS_20 = 20.times.map { |i| { title: "Post title #{i}", body: "Body content for item #{i} with 'quotes'", tag: "tag_#{i}" } }

# Warm up connection & schema
conn.quote_string(STR_PLAIN)
Pgq1Item.columns

UpstreamBench.report("quote_string (plain)") { conn.quote_string(STR_PLAIN) }
UpstreamBench.report("quote_string (escaped)") { conn.quote_string(STR_ESCAPED) }
UpstreamBench.report("quote (plain String)") { conn.quote(STR_PLAIN) }
UpstreamBench.report("where unprepared (3 string binds)") do
  Pgq1Item.where("title = ? AND body = ? AND tag = ?", STR_PLAIN, STR_ESCAPED, "tag_1").to_sql
end
UpstreamBench.report("insert_all SQL (20 rows x 3 strings)") do
  ActiveRecord::InsertAll.new(Pgq1Item.all, conn, ROWS_20, on_duplicate: :skip).to_sql
end
