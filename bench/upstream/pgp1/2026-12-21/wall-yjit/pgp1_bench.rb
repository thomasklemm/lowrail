# frozen_string_literal: true

require "active_record"

ActiveRecord::Base.establish_connection(
  adapter: "postgresql",
  database: "activerecord_unittest",
  username: ENV.fetch("PGUSER", "antigravity"),
  host: ENV.fetch("PGHOST", "/var/run/postgresql"),
  prepared_statements: true
)

conn = ActiveRecord::Base.lease_connection
conn.execute(<<~SQL)
  CREATE TABLE IF NOT EXISTS pgp1_items (
    id serial PRIMARY KEY,
    title varchar(255) NOT NULL,
    body text NOT NULL,
    tag varchar(64) NOT NULL
  )
SQL

class Pgp1Item < ActiveRecord::Base
  self.table_name = "pgp1_items"
end

ITEM = Pgp1Item.first || Pgp1Item.create!(title: "Hello", body: "World", tag: "rails")
RAW = conn.raw_connection
EMPTY_BINDS = [].freeze
SHORT_SQL = %q{SELECT "pgp1_items".* FROM "pgp1_items" WHERE "pgp1_items"."id" = $1 LIMIT $2}.freeze
LONG_SQL = (%q{SELECT "pgp1_items"."id", "pgp1_items"."title", "pgp1_items"."body", "pgp1_items"."tag" FROM "pgp1_items" WHERE } +
  (1..25).map { |i| %{"pgp1_items"."tag" != 't#{i}'} }.join(" AND ") +
  %q{ AND "pgp1_items"."id" = $1 LIMIT $2}).freeze

conn.send(:prepare_statement, SHORT_SQL, EMPTY_BINDS, RAW)
conn.send(:prepare_statement, LONG_SQL, EMPTY_BINDS, RAW)
Pgp1Item.find(ITEM.id)
Pgp1Item.where(title: "Hello").limit(1).to_a

UpstreamBench.report("prepare_statement (short 76B)") { conn.send(:prepare_statement, SHORT_SQL, EMPTY_BINDS, RAW) }
UpstreamBench.report("prepare_statement (long 1KB)") { conn.send(:prepare_statement, LONG_SQL, EMPTY_BINDS, RAW) }
UpstreamBench.report("Pgp1Item.find(id)") { Pgp1Item.find(ITEM.id) }
UpstreamBench.report("Pgp1Item.where(title:).limit(1).to_a") { Pgp1Item.where(title: "Hello").limit(1).to_a }
