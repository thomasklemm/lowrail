#!/bin/bash
# Spree's category rule spec against main and main plus the fix, in a database of its own
W=~/src/readiness/round-app-suites-2026-12-29; cd $W/suites/spree-core/cand/spree/core
export BUNDLE_PATH=$W/bundle/spree ECO_GEMFILE=Gemfile ECO_BUMPS="$(cd ~/workspace/repo; echo '{}')" DB=postgres DB_HOST=127.0.0.1 DB_USERNAME=postgres PGHOST=127.0.0.1 PGUSER=postgres LIB=core RAILS_ENV=test TEST_ENV_NUMBER=9
sed "s#$W/rails-cand#$HOME/src/bisect/thrfix#g" Gemfile.eco-cand.lock > Gemfile.eco-fix.lock; cp Gemfile.eco-cand Gemfile.eco-fix
dropdb --if-exists spree_core_spree_test_cand9; createdb spree_core_spree_test_cand9; pg_dump -s spree_core_spree_test_cand | psql -q spree_core_spree_test_cand9 > /dev/null 2>&1; pg_dump -a -t schema_migrations -t ar_internal_metadata spree_core_spree_test_cand | psql -q spree_core_spree_test_cand9 >/dev/null 2>&1
for l in cand fix; do export ECO_RAILS=$W/rails-cand; [ $l = fix ] && export ECO_RAILS=$HOME/src/bisect/thrfix; export BUNDLE_GEMFILE=$PWD/Gemfile.eco-$l
mise exec ruby@4.0.10 -- bundle exec rspec spec/models/spree/promotion/rules/category_spec.rb > /tmp/kw/spree-$l.log 2>&1; echo "$l: $(grep -aE '^[0-9]+ examples' /tmp/kw/spree-$l.log)"; grep -a "^rspec" /tmp/kw/spree-$l.log; [ -s /tmp/kw/spree-$l.log ] && grep -aE "^[0-9]+ examples" /tmp/kw/spree-$l.log >/dev/null || tail -5 /tmp/kw/spree-$l.log; done
