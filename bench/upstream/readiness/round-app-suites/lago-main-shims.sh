#!/bin/bash
# lago-main-shims.sh: what Lago needs to boot on main (docs/upstream/app-suites-2026-12-29.md). Main's tree only.
set -euo pipefail
dest=/tmp/readiness-gems/clickhouse-activerecord
if [ ! -d "$dest" ]; then # its open port to 8.2's query API, whose build_arel override drops main's second argument
  mkdir -p /tmp/readiness-gems
  git clone -q https://github.com/bryantraywick/clickhouse-activerecord "$dest.tmp"
  git -C "$dest.tmp" checkout -q -B main 164ec380396cca2b083e3ddaa456ac9a054b3f0a
  sed -i 's/arel = super(connection_or_aliases)$/arel = super(connection_or_aliases, aliases)/' "$dest.tmp/lib/core_extensions/active_record/relation.rb"
  GIT_AUTHOR_DATE=2000-01-01T00:00:00Z GIT_COMMITTER_DATE=2000-01-01T00:00:00Z \
    git -C "$dest.tmp" -c user.name=readiness -c user.email=readiness@invalid -c commit.gpgsign=false -c core.hooksPath=/dev/null commit -qam "build_arel takes aliases and tables"
  mv "$dest.tmp" "$dest"
fi
sed -i 's|^gem "clickhouse-activerecord", .*|gem "clickhouse-activerecord", git: "file:///tmp/readiness-gems/clickhouse-activerecord", branch: "main"|' Gemfile
# clickhouse-activerecord requires arel/visitors/to_sql, which needs Arel loaded; awesome_print 1.9.2 calls colorize_logging
sed -i 's|^Bundler.require(\*Rails.groups)|require "arel"\nActiveSupport::LogSubscriber.singleton_class.define_method(:colorize_logging) { ActiveSupport.colorize_logging }\n&|' config/application.rb
sed -i '/^ActiveJob::LogSubscriber.detach_from :active_job$/d' lib/active_job/json_log_subscriber.rb
echo 'ActiveRecord::Querying.module_eval { private def _sql_for_find(sql) = sanitize_sql(sql) }' > config/initializers/00_readiness_sql.rb # SU2
[ "$(git diff --name-only -- Gemfile config/application.rb lib/active_job/json_log_subscriber.rb | wc -l)" = 3 ]
# DatabaseCleaner 2.2.2 takes the lock of connections the pool reaper is using, which raises since rails/rails 654f756d5a
# and leaves the example's transaction open; the next deletion cleanup then deadlocks the worker. Skip idle connections first.
cat >> spec/support/monkey_patches/database_cleaner.rb <<'RUBY'
DatabaseCleaner::ActiveRecord::Transaction.class_eval do
  def clean
    connection_class.connection_pool.connections.each { |c| c.rollback_transaction if c.open_transactions > 0 }
    connection_class.connection_pool.release_connection
  end
end
RUBY
