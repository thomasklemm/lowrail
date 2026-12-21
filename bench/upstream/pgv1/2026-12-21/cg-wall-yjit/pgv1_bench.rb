# frozen_string_literal: true

require "pg"

conn = PG.connect(
  dbname: "activerecord_unittest",
  user: ENV.fetch("PGUSER", "antigravity"),
  host: ENV.fetch("PGHOST", "/var/run/postgresql")
)

R_1X5 = conn.exec("SELECT 1, 'alice', 'alice@example.com', '2026-12-21 10:00:00', NULL")
R_20X10 = conn.exec("SELECT g, 'title_' || g, 'body text for row ' || g, 'tag', (g % 2 = 0), NULL, now(), now(), g * 10, 'extra' FROM generate_series(1, 20) g")
R_100X15 = conn.exec("SELECT g, 'title_' || g, 'body text for row ' || g, 'tag', (g % 2 = 0), NULL, now(), now(), g * 10, 'c10', 'c11', 'c12', 'c13', 'c14', 'c15' FROM generate_series(1, 100) g")

UpstreamBench.report("PG::Result#values (1x5)") { R_1X5.values }
UpstreamBench.report("PG::Result#values (20x10)") { R_20X10.values }
UpstreamBench.report("PG::Result#values (100x15)") { R_100X15.values }
