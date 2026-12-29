#!/bin/bash
# hook_run.sh LABEL FILES...: webhook tests of rubygems.org on 8-1-stable and Rails main
C=~/src/readiness/round-app-suites-2026-12-29; label=$1; shift
export ECO_ROOT=$C ECO_RUBY=4.1.0 BUNDLE_PATH=$C/bundle/rubygems.org ECO_GEMFILE=Gemfile ECO_BUMPS='{"datadog" => "2.50.0"}' RAILS_ENV=test DB_HOST=127.0.0.1 PARALLEL_WORKERS=1 BUNDLE_WITHOUT="avo:development" DISABLE_DATABASE_ENVIRONMENT_CHECK=1
for t in base cand; do
  cd ~/src/bisect/rg/$t; cp ~/workspace/repo/bench/upstream/rgw1/queued_jobs_test.rb test/jobs/hook_probe_test.rb
  [ -f tmp/dbok ] || { bash ~/workspace/repo/bench/upstream/ecosystem/eco.sh $PWD $t bin/rails db:drop db:create db:schema:load > /tmp/hook-$t-db.log 2>&1 && touch tmp/dbok; }
  bash ~/workspace/repo/bench/upstream/ecosystem/eco.sh $PWD $t bin/rails test "$@" > /tmp/hook-$label-$t.log 2>&1
  echo "$label $t: $(grep -aE '^[0-9]+ (runs|tests)' /tmp/hook-$label-$t.log)"; grep -a "^PAYLOAD" /tmp/hook-$label-$t.log; grep -aE "^bin/rails test" /tmp/hook-$label-$t.log | sort
done
